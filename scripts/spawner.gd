class_name Spawner
extends Node

## Spawns pickups/obstacles above the screen, scrolls them down, and resolves
## hits against the Runner's current lane + jump state when they cross the
## hit band. Centralizing resolution here means every obstacle/pickup reuses
## the exact same hit-test instead of each entity checking itself.

signal pickup_collected(amount: float, was_pulled: bool)
signal pickup_spawned
signal obstacle_hit
signal missile_intercepted(world_pos: Vector2, resource_color: Color)
signal missile_missed
signal chaos_burst_started
signal pickup_stolen(world_pos: Vector2)
signal drop_collected(kind: int, world_pos: Vector2)
signal drop_landed(kind: int, world_pos: Vector2)
signal crate_opened(world_pos: Vector2)
signal near_miss(world_pos: Vector2)

const SPAWN_Y := -60.0
const HIT_BAND := 55.0
const DESPAWN_MARGIN := 250.0
# Pickup economy pass (.todo.md) - both raised from the original 0.5/1.0
# once the systems above landed and the economy had room to pay out faster.
const PICKUP_CHANCE := 0.56
# everything else (PICKUP_CHANCE-1.0) is an obstacle
const PICKUP_BASE_AMOUNT := 1.15

# Coin Trains (.todo.md Pickup economy pass) - periodic tightly-packed burst
# of pickups, spawned instantly rather than spread across the normal spawn
# cadence like the coin-stream system below, always in a different lane than
# the current/last coin stream so following the "obvious" path doesn't also
# catch the train - rewards a deliberate lane switch instead.
const COIN_TRAIN_LENGTH := 10
const COIN_TRAIN_SPACING := 34.0
const COIN_TRAIN_INTERVAL_MIN := 18.0
const COIN_TRAIN_INTERVAL_MAX := 30.0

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

# Mystery Crates (.todo.md More on-screen interactive chaos) - rarer than a
# normal pickup, sits in a lane like one, but resolved by tapping (own
# _active_crates array, mirrors _active_drops' shape) instead of the shared
# obstacle/pickup auto-resolve-on-lane-cross pipeline.
# Late-Game Screen Clutter (.todo.md) - scales up to MYSTERY_CRATE_CHANCE_MAX
# along drop_progress() so lategame gets busier, not just harder; see
# _mystery_crate_chance() below.
const MYSTERY_CRATE_CHANCE := 0.025
const MYSTERY_CRATE_CHANCE_MAX := 0.07
const CRATE_TAP_RADIUS := 50.0

# Near-miss callouts (.todo.md) - jump_progress() below this counts as a
# reactive, last-second dodge rather than a comfortably early one.
const NEAR_MISS_JUMP_PROGRESS := 0.3

# Drifting debris layer (.todo.md Late-Game Screen Clutter) - purely
# cosmetic, zero hit-test junk drifting diagonally across the whole screen
# (not lane-locked, unlike _spawn_decoy() below) at its own slow speed,
# deliberately independent of run_speed so it never reads as lane gameplay.
# Screen-wide and endless-mode-capable - reuses the same gen_*.png cast
# _spawn_decoy() draws from, just not level-8-only. Spawn rate scales with
# drop_progress() same as everything else on this progress curve.
const DEBRIS_PATHS := [
	"res://assets/sprites/gen_npc_farmer.png",
	"res://assets/sprites/gen_gyat_golem.png",
	"res://assets/sprites/gen_sigma_goblin.png",
	"res://assets/sprites/gen_ohio_rizzler.png",
	"res://assets/sprites/gen_skibidi_uncle.png",
	"res://assets/sprites/gen_fanum_tax.png",
	"res://assets/sprites/gen_mewing_monk.png",
]
const DEBRIS_INTERVAL_START := 14.0
const DEBRIS_INTERVAL_MIN := 3.0
const DEBRIS_SPEED_MIN := 20.0
const DEBRIS_SPEED_MAX := 45.0
const DEBRIS_SCALE := 0.4
const DEBRIS_OPACITY := 0.22

var lane_xs: Array = []
var hit_y: float = 500.0
var run_speed: float = 400.0
var run_progress: float = 0.0 # 0..1, mirrors main.gd's speed_intensity
var runner: Runner = null
var level_def: Dictionary = {} # empty = endless mode, no reskin/modifiers
var stolen_lane: int = -1 # Level 6: pickups spawned in this lane get stolen
var magnet_radius: float = 0.0 # Aura Magnet - 0 disables the pull entirely
var golden_touch_active: bool = false # Golden Touch - pickups spawn gold+shiny
var glitch_density_mult: float = 1.0 # Level 10 - main.gd pushes <1.0 while a glitch window is active, spawns more often
var clone_lanes: Array = [] # Runner Clones (.todo.md Crazy Power-ups) - lane indices with an active ghost clone, main.gd-owned

# Feral Mode (.todo.md Mode Stacking - "More modes to build toward") -
# opt-in double-edged-sword Power-up, main.gd-owned: massively tightens
# every spawn cadence below while it's active, the risk half of its
# massive-Aura-gain reward half (main.gd's idle_rate multiplier).
var feral_mode_active: bool = false
const FERAL_INTERVAL_MULT := 0.4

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
var _active_crates: Array = []
var _debris_t: float = 0.0
var _coin_train_t: float = 0.0
var _coin_train_next: float = 0.0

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
	_coin_train_next = randf_range(COIN_TRAIN_INTERVAL_MIN, COIN_TRAIN_INTERVAL_MAX)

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
	var result: float = clampf(base * level_def.get("interval_mult", 1.0) * glitch_density_mult, 0.1, 0.85)
	return result * FERAL_INTERVAL_MULT if feral_mode_active else result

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
	# same lane, so following the coin trail forces a jump right as you
	# collect instead of always being the safe lane.
	if _stream_end_obstacle_lane >= 0:
		var forced_lane: int = _stream_end_obstacle_lane
		_stream_end_obstacle_lane = -1
		_spawn_obstacle(forced_lane)
		return

	if _stream_remaining > 0:
		_stream_remaining -= 1
		_spawn_pickup(_stream_lane, true)
		if _stream_remaining == 0 and randf() < STREAM_END_OBSTACLE_CHANCE:
			_stream_end_obstacle_lane = _stream_lane
		return

	var lane: int = randi() % lane_xs.size()

	if randf() < _mystery_crate_chance():
		_spawn_crate(lane)
		return

	var roll: float = randf()
	if roll < PICKUP_CHANCE:
		if randf() < STREAM_START_CHANCE:
			_stream_lane = lane
			_stream_remaining = randi_range(STREAM_MIN_LEN, STREAM_MAX_LEN) - 1
		_spawn_pickup(lane, false)
	else:
		_spawn_obstacle(lane)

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

func _debris_interval() -> float:
	return lerpf(DEBRIS_INTERVAL_START, DEBRIS_INTERVAL_MIN, drop_progress())

## Enters from a random side edge, drifts diagonally to the opposite side at
## its own independent speed - never added to _active (no hit-test, matching
## _spawn_decoy() above), z_index pushed behind everything else so it always
## reads as background noise rather than competing with real gameplay.
func _spawn_debris() -> void:
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	var sprite := Sprite2D.new()
	sprite.texture = load(DEBRIS_PATHS[randi() % DEBRIS_PATHS.size()])
	sprite.modulate = Color(1, 1, 1, DEBRIS_OPACITY)
	sprite.scale = Vector2(DEBRIS_SCALE, DEBRIS_SCALE)
	sprite.z_index = -2

	var from_left: bool = randf() < 0.5
	var start_pos := Vector2(-40.0 if from_left else vp_size.x + 40.0, randf_range(-40.0, vp_size.y * 0.4))
	var end_pos := Vector2(vp_size.x + 40.0 if from_left else -40.0, randf_range(vp_size.y * 0.6, vp_size.y + 40.0))
	sprite.position = start_pos
	add_child(sprite)

	var speed: float = randf_range(DEBRIS_SPEED_MIN, DEBRIS_SPEED_MAX)
	var duration: float = start_pos.distance_to(end_pos) / speed
	var tween := sprite.create_tween()
	tween.tween_property(sprite, "position", end_pos, duration)
	tween.tween_callback(sprite.queue_free)

func _spawn_pickup(lane: int, trailing: bool) -> void:
	var pickup := RunnerPickup.new()
	pickup.lane = lane
	pickup.amount = PICKUP_BASE_AMOUNT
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

## Coin Trains (.todo.md Pickup economy pass) - COIN_TRAIN_LENGTH pickups
## spawned all at once, tightly stacked above the screen in one lane, rather
## than trickling out through the normal per-tick spawn cadence like the
## coin-stream system above. Always avoids _stream_lane (the current/last
## coin-stream lane) so the "obvious" path never also pays out the train.
func _spawn_coin_train() -> void:
	var choices: Array = []
	for i in range(lane_xs.size()):
		if i != _stream_lane:
			choices.append(i)
	if choices.is_empty():
		choices = [randi() % lane_xs.size()]
	var lane: int = choices[randi() % choices.size()]

	for i in range(COIN_TRAIN_LENGTH):
		var pickup := RunnerPickup.new()
		pickup.lane = lane
		pickup.amount = PICKUP_BASE_AMOUNT
		if not level_def.is_empty():
			pickup.tint = level_def.get("resource_color", Color(1, 1, 1, 1))
		if golden_touch_active:
			pickup.tint = Color(1.0, 0.85, 0.15)
			pickup.shine = true
		if i > 0:
			pickup.trail_length = COIN_TRAIN_SPACING
		pickup.position = Vector2(lane_xs[lane], SPAWN_Y - float(i) * COIN_TRAIN_SPACING)
		add_child(pickup)
		_active.append(pickup)
	pickup_spawned.emit()

## Public passthrough so a BossEntity's dodge phase can force a real lane
## obstacle through the normal hit-test path instead of needing its own.
func spawn_forced_obstacle(lane: int) -> void:
	_spawn_obstacle(lane)

func _spawn_obstacle(lane: int) -> void:
	var obstacle := RunnerObstacle.new()
	obstacle.lane = lane
	if not level_def.is_empty():
		obstacle.sprite = level_def.get("enemy_low", obstacle.sprite)
	obstacle.position = Vector2(lane_xs[lane], SPAWN_Y)
	add_child(obstacle)
	_active.append(obstacle)

func _spawn_crate(lane: int) -> void:
	var crate := MysteryCrate.new()
	crate.position = Vector2(lane_xs[lane], SPAWN_Y)
	add_child(crate)
	_active_crates.append(crate)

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

	for i in range(_active_crates.size() - 1, -1, -1):
		var crate = _active_crates[i]
		if not is_instance_valid(crate):
			_active_crates.remove_at(i)
			continue
		if crate.resolved:
			continue
		crate.position.y += run_speed * delta
		if crate.position.y > hit_y + DESPAWN_MARGIN:
			crate.queue_free()
			_active_crates.remove_at(i)

	if level_def.has("missile_rate"):
		_missile_t += delta
		var missile_interval: float = 1.0 / float(level_def.missile_rate)
		if feral_mode_active:
			missile_interval *= FERAL_INTERVAL_MULT
		if _missile_t >= missile_interval:
			_missile_t = 0.0
			spawn_missile()

	if level_def.is_empty():
		_projectile_t += delta
		var interval: float = lerpf(PROJECTILE_INTERVAL_START, PROJECTILE_INTERVAL_MIN, clampf(run_progress, 0.0, 1.0))
		if feral_mode_active:
			interval *= FERAL_INTERVAL_MULT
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

	_debris_t += delta
	if _debris_t >= _debris_interval():
		_debris_t = 0.0
		_spawn_debris()

	_coin_train_t += delta
	if _coin_train_t >= _coin_train_next:
		_coin_train_t = 0.0
		_coin_train_next = randf_range(COIN_TRAIN_INTERVAL_MIN, COIN_TRAIN_INTERVAL_MAX)
		_spawn_coin_train()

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
## Public (not `_drop_progress`) - Late-Game Screen Clutter (.todo.md) reuses
## this exact curve from main.gd for the Bonus Target/Mystery Crate cadence
## rather than duplicating the level-index-vs-run_progress branch a second
## time.
func drop_progress() -> float:
	if level_def.is_empty():
		return clampf(run_progress, 0.0, 1.0)
	return clampf((float(level_def.get("index", 1)) - 1.0) / 11.0, 0.0, 1.0)

func _drop_interval() -> float:
	var result: float = lerpf(DROP_INTERVAL_START, DROP_INTERVAL_MIN, drop_progress())
	return result * FERAL_INTERVAL_MULT if feral_mode_active else result

func _drop_fall_speed() -> float:
	return lerpf(DROP_SPEED_START, DROP_SPEED_MAX, drop_progress())

func _mystery_crate_chance() -> float:
	return lerpf(MYSTERY_CRATE_CHANCE, MYSTERY_CRATE_CHANCE_MAX, drop_progress())

## forced_kind: -1 (default) rolls DROP_GOOD_CHANCE normally, otherwise
## forces a specific FallingDrop.Kind - see spawn_forced_good_drop() below.
func _spawn_drop(forced_kind: int = -1) -> void:
	var drop := FallingDrop.new()
	if forced_kind >= 0:
		drop.kind = forced_kind
	else:
		drop.kind = FallingDrop.Kind.GOOD if randf() < DROP_GOOD_CHANCE else FallingDrop.Kind.STINKY
	drop.fall_speed = _drop_fall_speed()
	var vp_w: float = get_viewport().get_visible_rect().size.x
	drop.position = Vector2(randf_range(60.0, vp_w - 60.0), DROP_SPAWN_Y)
	add_child(drop)
	_active_drops.append(drop)

## Hidden synergy (.todo.md Mode Stacking) - a maxed NPC Goy swarm auto-
## intercepting during Overclocked Rizz has a small chance to spawn a free
## guaranteed-good Falling Drop (main.gd._update_defenders()) instead of
## just surviving.
func spawn_forced_good_drop() -> void:
	_spawn_drop(FallingDrop.Kind.GOOD)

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

func try_tap_crate(screen_pos: Vector2) -> bool:
	for crate in _active_crates:
		if is_instance_valid(crate) and not crate.resolved and crate.global_position.distance_to(screen_pos) <= CRATE_TAP_RADIUS:
			var pos: Vector2 = crate.global_position
			crate.resolve()
			crate_opened.emit(pos)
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
	for crate in _active_crates:
		if is_instance_valid(crate):
			crate.queue_free()
	_active_crates.clear()

func _resolve(node: Node2D) -> void:
	if node.lane != runner.lane:
		# Runner Clones (.todo.md Crazy Power-ups) - a pickup reaching a lane
		# with an active ghost clone gets auto-collected the same way a real
		# collect does (main.gd._on_pickup_collected() can't tell the two
		# apart), but obstacles in a clone lane are still fully ignored - the
		# real runner still has to dodge normally in its own lane.
		if node is RunnerPickup and not node.stolen and clone_lanes.has(node.lane):
			pickup_collected.emit(node.amount, false)
			node.resolve_collect()
		return
	if node is RunnerPickup:
		if node.stolen:
			pickup_stolen.emit(node.global_position)
		else:
			pickup_collected.emit(node.amount, node.pulled)
			node.resolve_collect()
	elif not runner.is_jumping:
		obstacle_hit.emit()
		node.play_hit_and_die()
	else:
		# Successfully dodged - near-miss callouts (.todo.md): a low jump
		# progress here means the jump only just started, i.e. a reactive,
		# last-second dodge rather than a comfortably early one.
		var progress: float = runner.jump_progress()
		if progress >= 0.0 and progress <= NEAR_MISS_JUMP_PROGRESS:
			near_miss.emit(node.global_position)
