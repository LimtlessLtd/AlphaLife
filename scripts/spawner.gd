class_name Spawner
extends Node

## Spawns pickups/obstacles above the screen, scrolls them down, and resolves
## hits against the Runner's current lane + jump/slide state when they cross
## the hit band. Centralizing resolution here means every obstacle/pickup
## reuses the exact same hit-test instead of each entity checking itself.

signal pickup_collected(amount: float)
signal pickup_spawned
signal obstacle_hit
signal missile_intercepted(world_pos: Vector2, resource_color: Color)
signal missile_missed
signal chaos_burst_started
signal pickup_stolen(world_pos: Vector2)
signal drop_collected(kind: int, world_pos: Vector2)
signal drop_landed(kind: int, world_pos: Vector2)

const SPAWN_Y := -60.0
const HIT_BAND := 55.0
const DESPAWN_MARGIN := 250.0
const PICKUP_CHANCE := 0.5
const LOW_OBSTACLE_CHANCE := 0.25 # cumulative: 0.5-0.75
# everything else (0.75-1.0) is a HIGH obstacle

# Coin-stream tuning (item 2, .todo.md): pickups form a short flowing ribbon
# down one lane instead of fully independent single coins, so a distracted
# player has a visible "path" to follow without thinking.
const STREAM_MIN_LEN := 3
const STREAM_MAX_LEN := 6
const STREAM_START_CHANCE := 0.4
const STREAM_END_OBSTACLE_CHANCE := 0.55 # route the tail of a stream into a skill check

# Incoming Projectiles (.todo.md Shop Rework) - endless-mode-only hazard that
# reuses Missile/missile_rate's existing telegraph+homing behavior. Interval
# tightens as run_progress (main.gd's speed_intensity) climbs, same "scales
# with progress" idea run_speed's own ramp already uses.
const PROJECTILE_INTERVAL_START := 25.0
const PROJECTILE_INTERVAL_MIN := 10.0

# Aura Magnet (.todo.md Shop Rework) - px/s pickups accelerate sideways once
# inside magnet_radius, on top of their normal downward scroll speed.
const MAGNET_PULL_SPEED := 260.0

# Falling Drops (.todo.md) - screen-wide, not lane-locked. Interval/speed
# scale with level index (Level Mode) or run_progress (endless), same
# "scales with progress" shape as Incoming Projectiles above.
const DROP_INTERVAL_START := 25.0
const DROP_INTERVAL_MIN := 4.0
const DROP_SPEED_START := 120.0
const DROP_SPEED_MAX := 700.0
const DROP_SPAWN_Y := -40.0
const DROP_TAP_RADIUS := 50.0
const DROP_GOOD_CHANCE := 0.65

var lane_xs: Array = []
var hit_y: float = 500.0
var run_speed: float = 400.0
var run_progress: float = 0.0 # 0..1, mirrors main.gd's speed_intensity
var runner: Runner = null
var level_def: Dictionary = {} # empty = endless mode, no reskin/modifiers
var stolen_lane: int = -1 # Level 6: pickups spawned in this lane get stolen
var magnet_radius: float = 0.0 # Aura Magnet - 0 disables the pull entirely
var golden_touch_active: bool = false # Golden Touch - pickups spawn gold+shiny

var _active: Array[RunnerEntity] = []
var _timer: Timer
var _stream_lane: int = -1
var _stream_remaining: int = 0
var _stream_end_obstacle_lane: int = -1
var _active_missiles: Array = []
var _missile_t: float = 0.0
var _projectile_t: float = 0.0
var _chaos_t: float = 0.0
var _in_chaos: bool = false
var _active_drops: Array = []
var _drop_t: float = 0.0

func setup(p_lane_xs: Array, p_hit_y: float, p_runner: Runner, p_level_def: Dictionary = {}) -> void:
	lane_xs = p_lane_xs
	hit_y = p_hit_y
	runner = p_runner
	level_def = p_level_def
	_timer = Timer.new()
	_timer.one_shot = true
	add_child(_timer)
	_timer.timeout.connect(_on_timer_timeout)
	_schedule_next()

func _interval() -> float:
	if level_def.has("beat_interval"):
		# Level 1: fixed steady cadence instead of the speed-reactive one, so
		# dodging reads as hitting a beat rather than reacting to chaos.
		return level_def.beat_interval
	if level_def.has("chaos_calm"):
		# Level 2: calm/chaos cycle instead of a flat rate - density spikes
		# hard during a burst, then eases back off.
		return 0.18 if _in_chaos else 0.7
	# Spawn interval shrinks as run_speed climbs - the difficulty ramp lives
	# entirely in main.gd's run_speed value, this just reacts to it.
	var base: float = clampf(0.85 - run_speed / 1300.0, 0.2, 0.85)
	return clampf(base * level_def.get("interval_mult", 1.0), 0.1, 0.85)

func _schedule_next() -> void:
	_timer.start(_interval())

func _on_timer_timeout() -> void:
	if level_def.has("beat_interval"):
		# Level 1: audible tick on every fixed-cadence spawn, so dodging reads
		# as hitting a beat rather than reacting to randomized chaos.
		SFX.play_beat_tick()
	_spawn_one()
	_schedule_next()

func _spawn_one() -> void:
	# Tail of a finished stream can route straight into an obstacle in that
	# same lane, so following the coin trail forces a jump/slide right as
	# you collect instead of always being the safe lane.
	if _stream_end_obstacle_lane >= 0:
		var forced_lane: int = _stream_end_obstacle_lane
		_stream_end_obstacle_lane = -1
		_spawn_obstacle(forced_lane, randi() % 2 == 0)
		return

	if _stream_remaining > 0:
		_stream_remaining -= 1
		_spawn_pickup(_stream_lane, true)
		if _stream_remaining == 0 and randf() < STREAM_END_OBSTACLE_CHANCE:
			_stream_end_obstacle_lane = _stream_lane
		return

	var lane: int = randi() % lane_xs.size()
	var roll: float = randf()
	if roll < PICKUP_CHANCE:
		if randf() < STREAM_START_CHANCE:
			_stream_lane = lane
			_stream_remaining = randi_range(STREAM_MIN_LEN, STREAM_MAX_LEN) - 1
		_spawn_pickup(lane, false)
	elif roll < PICKUP_CHANCE + LOW_OBSTACLE_CHANCE:
		_spawn_obstacle(lane, false)
	else:
		_spawn_obstacle(lane, true)

	if level_def.has("decoy_chance") and randf() < level_def.decoy_chance:
		_spawn_decoy()

## Level 8: a purely decorative lookalike NPC drifting down a lane - never
## added to _active, never hit-tested, exists only to be visual noise next
## to the real (shine-tagged) pickups.
func _spawn_decoy() -> void:
	var lane: int = randi() % lane_xs.size()
	var decoy := Sprite2D.new()
	decoy.texture = load("res://assets/sprites/gen_npc_farmer.png")
	decoy.modulate = Color(1, 1, 1, 0.65)
	decoy.scale = Vector2(0.55, 0.55)
	decoy.position = Vector2(lane_xs[lane], SPAWN_Y)
	add_child(decoy)
	var travel: float = (hit_y + DESPAWN_MARGIN) - SPAWN_Y
	var duration: float = travel / maxf(run_speed, 50.0)
	var tween := decoy.create_tween()
	tween.tween_property(decoy, "position:y", hit_y + DESPAWN_MARGIN, duration)
	tween.tween_callback(decoy.queue_free)

func _spawn_pickup(lane: int, trailing: bool) -> void:
	var pickup := RunnerPickup.new()
	pickup.lane = lane
	pickup.amount = 1.0
	pickup.stolen = (lane == stolen_lane)
	if not level_def.is_empty():
		pickup.tint = level_def.get("resource_color", Color(1, 1, 1, 1))
		pickup.shine = level_def.has("decoy_chance")
	if golden_touch_active:
		# Golden Touch (.todo.md Shop Rework) - reuses Level 8's existing
		# periodic-flash "shine" tell as the sparkle, wins over any level tint.
		pickup.tint = Color(1.0, 0.85, 0.15)
		pickup.shine = true
	if trailing:
		# Faint connector reaching back toward the previous coin in this
		# stream, spaced to match how far apart same-lane spawns land.
		pickup.trail_length = _interval() * run_speed
	pickup.position = Vector2(lane_xs[lane], SPAWN_Y)
	add_child(pickup)
	_active.append(pickup)
	pickup_spawned.emit()

## Public passthrough so a BossEntity's dodge phase can force a real lane
## obstacle through the normal hit-test path instead of needing its own.
func spawn_forced_obstacle(lane: int, is_high: bool) -> void:
	_spawn_obstacle(lane, is_high)

func _spawn_obstacle(lane: int, is_high: bool) -> void:
	var obstacle := RunnerObstacle.new()
	obstacle.kind = RunnerObstacle.Kind.HIGH if is_high else RunnerObstacle.Kind.LOW
	obstacle.lane = lane
	if not level_def.is_empty():
		obstacle.sprite_low = level_def.get("enemy_low", obstacle.sprite_low)
		obstacle.sprite_high = level_def.get("enemy_high", obstacle.sprite_high)
	obstacle.position = Vector2(lane_xs[lane], SPAWN_Y)
	add_child(obstacle)
	_active.append(obstacle)

func _process(delta: float) -> void:
	for i in range(_active.size() - 1, -1, -1):
		var node = _active[i]
		if not is_instance_valid(node):
			_active.remove_at(i)
			continue
		node.position.y += run_speed * delta
		if magnet_radius > 0.0 and node is RunnerPickup and not node.resolved and not node.stolen:
			var d: float = node.global_position.distance_to(runner.global_position)
			if d <= magnet_radius:
				if not node.pulled:
					node.set_pulled(true)
				node.lane = runner.lane
				node.position.x = move_toward(node.position.x, runner.global_position.x, MAGNET_PULL_SPEED * delta)
			elif node.pulled:
				node.set_pulled(false)
		if not node.resolved and node.position.y >= hit_y - HIT_BAND and node.position.y <= hit_y + HIT_BAND:
			node.resolved = true
			_resolve(node)
		if node.position.y > hit_y + DESPAWN_MARGIN:
			node.queue_free()
			_active.remove_at(i)

	if level_def.has("missile_rate"):
		_missile_t += delta
		if _missile_t >= 1.0 / float(level_def.missile_rate):
			_missile_t = 0.0
			spawn_missile()

	if level_def.is_empty():
		_projectile_t += delta
		var interval: float = lerpf(PROJECTILE_INTERVAL_START, PROJECTILE_INTERVAL_MIN, clampf(run_progress, 0.0, 1.0))
		if _projectile_t >= interval:
			_projectile_t = 0.0
			spawn_missile()

	_drop_t += delta
	if _drop_t >= _drop_interval() * randf_range(0.8, 1.2):
		_drop_t = 0.0
		_spawn_drop()
	for i in range(_active_drops.size() - 1, -1, -1):
		var drop = _active_drops[i]
		if not is_instance_valid(drop):
			_active_drops.remove_at(i)
			continue
		if drop.resolved:
			continue
		drop.position.y += drop.fall_speed * delta
		if drop.position.y >= hit_y:
			drop.resolved = true
			drop_landed.emit(drop.kind, drop.global_position)
			drop.queue_free()
			_active_drops.remove_at(i)

	if level_def.has("chaos_calm"):
		_chaos_t += delta
		var period: float = level_def.chaos_burst if _in_chaos else level_def.chaos_calm
		if _chaos_t >= period:
			_chaos_t = 0.0
			_in_chaos = not _in_chaos
			if _in_chaos:
				chaos_burst_started.emit()

	for i in range(_active_missiles.size() - 1, -1, -1):
		if not is_instance_valid(_active_missiles[i]):
			_active_missiles.remove_at(i)

## Public so boss/level-specific code can request an extra missile on top of
## the passive level_def.missile_rate cadence (e.g. a boss's swipe attack).
func spawn_missile() -> void:
	var missile := Missile.new()
	var edge_x: float = lane_xs[randi() % lane_xs.size()] + randf_range(-40.0, 40.0)
	add_child(missile)
	missile.setup(Vector2(edge_x, SPAWN_Y - 40.0), runner)
	missile.intercepted.connect(_on_missile_intercepted.bind(missile))
	missile.landed.connect(_on_missile_landed)
	_active_missiles.append(missile)

## 0..1 - level index 1..12 in Level Mode, run_progress (speed_intensity) in
## endless mode, same "scales with progress" idea used elsewhere in this file.
func _drop_progress() -> float:
	if level_def.is_empty():
		return clampf(run_progress, 0.0, 1.0)
	return clampf((float(level_def.get("index", 1)) - 1.0) / 11.0, 0.0, 1.0)

func _drop_interval() -> float:
	return lerpf(DROP_INTERVAL_START, DROP_INTERVAL_MIN, _drop_progress())

func _drop_fall_speed() -> float:
	return lerpf(DROP_SPEED_START, DROP_SPEED_MAX, _drop_progress())

func _spawn_drop() -> void:
	var drop := FallingDrop.new()
	drop.kind = FallingDrop.Kind.GOOD if randf() < DROP_GOOD_CHANCE else FallingDrop.Kind.STINKY
	drop.fall_speed = _drop_fall_speed()
	var vp_w: float = get_viewport().get_visible_rect().size.x
	drop.position = Vector2(randf_range(60.0, vp_w - 60.0), DROP_SPAWN_Y)
	add_child(drop)
	_active_drops.append(drop)

## Same tap-radius-hit-test shape as try_intercept_missile() above - works
## for both a good drop (claim the reward) and a stinky one (destroy it
## harmlessly before it lands), main.gd's drop_collected handler tells them apart.
func try_tap_drop(screen_pos: Vector2) -> bool:
	for drop in _active_drops:
		if is_instance_valid(drop) and not drop.resolved and drop.global_position.distance_to(screen_pos) <= DROP_TAP_RADIUS:
			var kind: int = drop.kind
			var pos: Vector2 = drop.global_position
			drop.resolve()
			drop_collected.emit(kind, pos)
			return true
	return false

func try_intercept_missile(screen_pos: Vector2) -> bool:
	for m in _active_missiles:
		if is_instance_valid(m) and not m.resolved and m.global_position.distance_to(screen_pos) <= Missile.INTERCEPT_RADIUS:
			m.intercept()
			return true
	return false

## NPC Goy (.todo.md Shop Rework Defenders) - same intercept() path/reward
## as a manual tap, just picked automatically instead of by screen position.
func auto_intercept_one() -> bool:
	for m in _active_missiles:
		if is_instance_valid(m) and not m.resolved:
			m.intercept()
			return true
	return false

func _on_missile_intercepted(missile: Missile) -> void:
	missile_intercepted.emit(missile.global_position, level_def.get("resource_color", Color(1.0, 0.85, 0.2)))

func _on_missile_landed() -> void:
	missile_missed.emit()

## Called once by main.gd on level end - Timer callbacks and this node's own
## _process keep running independently of main.gd's own frame gate (Godot
## doesn't cascade set_process(false) to children, and this project's hard
## rule against get_tree().paused rules out the built-in pause system), so
## the level would otherwise keep spawning forever behind the result card.
func stop_and_clear() -> void:
	_timer.stop()
	set_process(false)
	for node in _active:
		if is_instance_valid(node):
			node.queue_free()
	_active.clear()
	for m in _active_missiles:
		if is_instance_valid(m):
			m.queue_free()
	_active_missiles.clear()
	for drop in _active_drops:
		if is_instance_valid(drop):
			drop.queue_free()
	_active_drops.clear()

func _resolve(node: Node2D) -> void:
	if node.lane != runner.lane:
		return
	if node is RunnerPickup:
		if node.stolen:
			pickup_stolen.emit(node.global_position)
		else:
			pickup_collected.emit(node.amount)
			node.resolve_collect()
	else:
		var dodged: bool = (node.kind == RunnerObstacle.Kind.LOW and runner.is_jumping) or \
			(node.kind == RunnerObstacle.Kind.HIGH and runner.is_sliding)
		if not dodged:
			obstacle_hit.emit()
			node.play_hit_and_die()
