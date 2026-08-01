class_name Runner
extends Node2D

## The player-controlled character: 3-lane switching, jump (over obstacles).
## Hit-resolution against obstacles/pickups lives in Spawner, which reads
## `lane`, `is_jumping` from here.

signal tapped(screen_pos: Vector2)

const JUMP_DURATION := 0.5
const JUMP_HEIGHT_DEFAULT := 90.0
const LANE_LERP_SPEED := 12.0
const SWIPE_MIN_DISTANCE := 40.0
const TRAIL_INTERVAL := 0.05
const STINK_PUFF_INTERVAL := 0.15

var lane_xs: Array = []
var lane: int = 1
var target_x: float = 0.0
var is_jumping: bool = false
var run_speed: float = 400.0
var is_alpha: bool = false
var is_overclocked_rizz: bool = false # Mode Stacking (.todo.md) - purely visual, only meaningful while is_alpha
var is_stinky: bool = false # Stinky Mode (.todo.md) - purely visual, main.gd owns the streak
var controls_reversed: bool = false # Level 10: lane direction remapped
var jump_height: float = JUMP_HEIGHT_DEFAULT # Vibe of the Day (.todo.md Fresh Ideas) - endless-only "higher jump" daily modifier, main.gd-owned

# Shop Rework power-ups (.todo.md) - purely visual state pushed by main.gd.
var is_overclock: bool = false
var is_golden: bool = false # Fresh Ideas (.todo.md) - Golden Touch's sparkle, extended from pickups to the runner itself
var magnet_radius: float = 0.0
var shield_owned: bool = false
var shield_ready: bool = false
var shield_cd_ratio: float = 0.0 # 0..1 while recharging, ignored once ready

# Reactive runner appearance (.todo.md Fresh Ideas) - "not a skin catalog",
# the runner's current look continuously reflects current state instead of
# a discrete cosmetic equipped once. power_tier (0..1): how far banked
# lifetime total_collected has climbed Generators.LIST's cost ladder,
# main.gd-owned. hype (0..1): the same run-speed/combo signal driving
# Music.set_intensity()/camera micro-shake, so audio + camera + runner
# appearance all read one shared number instead of just two of the three.
# Both drive _halo (continuous, not one-shot like _spawn_trail_ghost()/
# _spawn_stink_puff() below) - a base-tier floor with combo bursts on top,
# not two separate effects competing for attention.
var power_tier: float = 0.0
var hype: float = 0.0

var _trail_t: float = 0.0
var _stink_t: float = 0.0

var _jump_t: float = 0.0
var _bob_t: float = 0.0
var _base_y: float = 0.0
var _visual: Node2D
var _sprite: Sprite2D
var _halo: CPUParticles2D
var _touch_start: Vector2 = Vector2.ZERO
var _touch_active: bool = false

func setup(p_lane_xs: Array, p_base_y: float) -> void:
	lane_xs = p_lane_xs
	_base_y = p_base_y
	lane = 1
	target_x = lane_xs[lane]
	position = Vector2(target_x, _base_y)

func _ready() -> void:
	# _visual's origin sits at the feet (same as Runner's own origin), so
	# rotating IT (not the sprite directly) pivots naturally around the feet
	# for the lane-lean effect below.
	_visual = Node2D.new()
	add_child(_visual)

	_sprite = Sprite2D.new()
	_sprite.texture = load("res://assets/sprites/runner.png")
	_sprite.centered = false
	_sprite.position = Vector2(-32, -100)
	_visual.add_child(_sprite)

	# Reactive runner appearance's continuous halo (.todo.md Fresh Ideas) -
	# starts silent (set_power_tier()/set_hype() below turn it on), unlike
	# the one-shot bursts elsewhere in this file.
	_halo = CPUParticles2D.new()
	_halo.position = Vector2(0, -60)
	_halo.z_index = -1
	_halo.emitting = false
	_halo.amount = 1
	_halo.lifetime = 0.9
	_halo.direction = Vector2.UP
	_halo.spread = 180.0
	_halo.gravity = Vector2.ZERO
	_halo.initial_velocity_min = 6.0
	_halo.initial_velocity_max = 16.0
	_halo.scale_amount_min = 1.5
	_halo.scale_amount_max = 3.0
	_halo.color = Color(1.0, 0.85, 0.5, 0.5)
	add_child(_halo)

func set_controls_reversed(active: bool) -> void:
	controls_reversed = active

func set_alpha(active: bool) -> void:
	is_alpha = active
	_update_modulate()

## Mode Stacking (.todo.md) - a third tint layered on top of Alpha's gold,
## only ever meaningful while is_alpha is also true (main.gd force-clears
## this the moment Alpha Life itself ends).
func set_overclocked_rizz(active: bool) -> void:
	is_overclocked_rizz = active
	_update_modulate()

## Stinky Mode (.todo.md) - starts/stops the continuous low-opacity puff
## trail below; the streak/threshold logic itself all lives in main.gd,
## Runner just renders whatever state it's told.
func set_stinky(active: bool) -> void:
	is_stinky = active
	_stink_t = 0.0

## Overclock Shift (.todo.md Shop Rework): orange tint while active, loses
## out to Alpha Life's gold tint if both are somehow active at once.
func set_overclock(active: bool) -> void:
	if is_overclock == active:
		return
	is_overclock = active
	_update_modulate()

## Golden Touch (.todo.md Fresh Ideas) - extends the pickup sparkle tint to
## the runner itself, same priority slot as set_overclock() above.
func set_golden(active: bool) -> void:
	if is_golden == active:
		return
	is_golden = active
	_update_modulate()

func _update_modulate() -> void:
	if is_alpha and is_overclocked_rizz:
		_sprite.modulate = Color(1.8, 0.5, 1.3)
	elif is_alpha:
		_sprite.modulate = Color(1.7, 1.35, 0.4)
	elif is_overclock:
		_sprite.modulate = Color(1.6, 1.0, 0.4)
	elif is_golden:
		_sprite.modulate = Color(1.6, 1.4, 0.5)
	else:
		# Reactive runner appearance's base power tier (.todo.md Fresh Ideas) -
		# the only branch driven by a continuous float instead of a bool
		# state - warms/brightens smoothly toward gold as power_tier climbs,
		# rather than a flat white "nothing active" default.
		_sprite.modulate = Color(1, 1, 1).lerp(Color(1.25, 1.1, 0.75), power_tier)

## Reactive runner appearance (.todo.md Fresh Ideas) - base power tier, 0..1.
func set_power_tier(t: float) -> void:
	power_tier = clampf(t, 0.0, 1.0)
	_update_modulate()
	_update_halo()

## Reactive runner appearance (.todo.md Fresh Ideas) - real-time combo
## ("rizz") reactivity, 0..1, same hype signal main.gd feeds Music/camera.
func set_hype(t: float) -> void:
	hype = clampf(t, 0.0, 1.0)
	_update_halo()

func _update_halo() -> void:
	var strength: float = clampf(power_tier * 0.6 + hype * 0.6, 0.0, 1.0)
	_halo.emitting = strength > 0.05
	_halo.amount = clampi(int(strength * 10.0) + 1, 1, 12)
	_halo.initial_velocity_max = 10.0 + strength * 20.0

## Aura Magnet radius ring (.todo.md Shop Rework) - 0 hides it.
func set_magnet_radius(r: float) -> void:
	if magnet_radius != r:
		magnet_radius = r
		queue_redraw()

## Combo Shield bubble/cooldown ring (.todo.md Shop Rework) - hidden entirely
## until owned; shows a filled bubble while ready, a recharging ring while not.
func set_shield_state(owned: bool, ready: bool, cd_ratio: float) -> void:
	shield_owned = owned
	shield_ready = ready
	shield_cd_ratio = cd_ratio
	queue_redraw()

func _draw() -> void:
	var center := Vector2(0, -60)
	if magnet_radius > 0.0:
		draw_arc(center, magnet_radius, 0, TAU, 48, Color(0.4, 0.9, 1.0, 0.35), 3.0)
	if shield_owned:
		if shield_ready:
			draw_circle(center, 62.0, Color(0.2, 0.85, 1.0, 0.16))
			draw_arc(center, 62.0, 0, TAU, 48, Color(0.3, 0.9, 1.0, 0.6), 2.5)
		else:
			draw_arc(center, 62.0, -PI / 2.0, -PI / 2.0 + TAU * clampf(shield_cd_ratio, 0.0, 1.0), 48, Color(0.3, 0.9, 1.0, 0.5), 3.0)

func _spawn_trail_ghost() -> void:
	var ghost := Sprite2D.new()
	ghost.texture = _sprite.texture
	ghost.centered = _sprite.centered
	ghost.global_position = _sprite.global_position
	ghost.global_rotation = _sprite.global_rotation
	ghost.global_scale = _sprite.global_scale
	ghost.modulate = Color(1.7, 1.35, 0.3, 0.45)
	ghost.z_index = -1
	get_parent().add_child(ghost)
	var tween := ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, 0.35)
	tween.tween_callback(ghost.queue_free)

## Stinky Mode's continuous stink-cloud trail - a low-opacity puff spawned on
## a timer while is_stinky, same spawn_burst-style one-shot CPUParticles2D
## main.gd already uses for hit/pickup bursts, just smaller/dimmer and
## repeated instead of a single explosive pop.
func _spawn_stink_puff() -> void:
	var particles := CPUParticles2D.new()
	get_parent().add_child(particles)
	particles.global_position = _sprite.global_position + Vector2(0, -50)
	particles.z_index = -1
	particles.emitting = true
	particles.one_shot = true
	particles.amount = 4
	particles.lifetime = 0.7
	particles.explosiveness = 0.5
	particles.direction = Vector2.UP
	particles.spread = 60.0
	particles.gravity = Vector2(0, -25)
	particles.initial_velocity_min = 8.0
	particles.initial_velocity_max = 26.0
	particles.scale_amount_min = 2.5
	particles.scale_amount_max = 4.5
	particles.color = Color(0.45, 0.4, 0.15, 0.3)
	get_tree().create_timer(0.9).timeout.connect(particles.queue_free)

func move_lane(delta_lane: int) -> void:
	lane = clampi(lane + delta_lane, 0, lane_xs.size() - 1)
	target_x = lane_xs[lane]

func start_jump() -> void:
	if is_jumping:
		return
	is_jumping = true
	_jump_t = 0.0

## Near-miss callouts (.todo.md More on-screen interactive chaos) - 0..1
## progress through the current jump's arc, or -1 if not jumping. Spawner
## reads this to judge dodge timing without reaching into Runner's private
## jump state directly - a low value means the jump only just started, i.e.
## a reactive, last-second dodge rather than a comfortably early one.
func jump_progress() -> float:
	return _jump_t / JUMP_DURATION if is_jumping else -1.0

func _process(delta: float) -> void:
	var lane_delta: float = target_x - position.x
	position.x = lerp(position.x, target_x, minf(1.0, LANE_LERP_SPEED * delta))

	if is_jumping:
		_jump_t += delta
		var progress: float = _jump_t / JUMP_DURATION
		position.y = _base_y - sin(progress * PI) * jump_height
		if _jump_t >= JUMP_DURATION:
			is_jumping = false
			position.y = _base_y
	else:
		position.y = _base_y

	# Idle run-cycle bob so standing-still-and-scrolling doesn't read as
	# static - frequency scales with run_speed so it visibly quickens as the
	# run speeds up. Suppressed during jump so it doesn't fight the arc.
	var bob: float = 0.0
	if not is_jumping:
		_bob_t += delta * (4.0 + run_speed / 150.0)
		bob = sin(_bob_t * TAU) * 5.0
	_visual.position.y = bob

	# Leans into lane changes - fades to upright as the lerp catches up.
	_visual.rotation = clampf(lane_delta / 60.0, -1.0, 1.0) * 0.18

	if is_alpha:
		_trail_t += delta
		if _trail_t >= TRAIL_INTERVAL:
			_trail_t = 0.0
			_spawn_trail_ghost()

	if is_stinky:
		_stink_t += delta
		if _stink_t >= STINK_PUFF_INTERVAL:
			_stink_t = 0.0
			_spawn_stink_puff()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_LEFT, KEY_A:
				move_lane(1 if controls_reversed else -1)
			KEY_RIGHT, KEY_D:
				move_lane(-1 if controls_reversed else 1)
			KEY_UP, KEY_W, KEY_SPACE:
				start_jump()
	elif event is InputEventScreenTouch:
		if event.pressed:
			_touch_start = event.position
			_touch_active = true
		elif _touch_active:
			_touch_active = false
			var delta: Vector2 = event.position - _touch_start
			# A short tap (below swipe distance) doesn't steer - it's the
			# clicker-game half of this project: tap the runner for a small
			# bonus instead of only earning Aura through lane pickups.
			if delta.length() < SWIPE_MIN_DISTANCE:
				tapped.emit(event.position)
			else:
				_resolve_swipe(delta)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			tapped.emit(event.position)

func _resolve_swipe(delta: Vector2) -> void:
	if abs(delta.x) > abs(delta.y):
		var dir: int = 1 if delta.x > 0 else -1
		if controls_reversed:
			dir = -dir
		move_lane(dir)
	elif delta.y < 0:
		start_jump()
	# Swipe-down is intentionally a no-op now that slide is gone - a mis-swipe
	# shouldn't do anything unexpected.
