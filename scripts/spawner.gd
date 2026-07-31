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

var lane_xs: Array = []
var hit_y: float = 500.0
var run_speed: float = 400.0
var runner: Runner = null
var level_def: Dictionary = {} # empty = endless mode, no reskin/modifiers
var stolen_lane: int = -1 # Level 6: pickups spawned in this lane get stolen

var _active: Array[RunnerEntity] = []
var _timer: Timer
var _stream_lane: int = -1
var _stream_remaining: int = 0
var _stream_end_obstacle_lane: int = -1
var _active_missiles: Array = []
var _missile_t: float = 0.0
var _chaos_t: float = 0.0
var _in_chaos: bool = false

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
	decoy.texture = load("res://assets/sprites/gen_npc_farmer.svg")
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

func try_intercept_missile(screen_pos: Vector2) -> bool:
	for m in _active_missiles:
		if is_instance_valid(m) and not m.resolved and m.global_position.distance_to(screen_pos) <= Missile.INTERCEPT_RADIUS:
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

func _resolve(node: Node2D) -> void:
	if node.lane != runner.lane:
		return
	if node is RunnerPickup:
		if node.stolen:
			pickup_stolen.emit(node.global_position)
		else:
			pickup_collected.emit(node.amount)
	else:
		var dodged: bool = (node.kind == RunnerObstacle.Kind.LOW and runner.is_jumping) or \
			(node.kind == RunnerObstacle.Kind.HIGH and runner.is_sliding)
		if not dodged:
			obstacle_hit.emit()
			node.play_hit_and_die()
