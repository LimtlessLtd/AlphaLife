class_name Runner
extends Node2D

## The player-controlled character: 3-lane switching, jump (over LOW obstacles),
## slide (under HIGH obstacles). Hit-resolution against obstacles/pickups lives
## in Spawner, which reads `lane`, `is_jumping`, `is_sliding` from here.

signal tapped(screen_pos: Vector2)

const JUMP_DURATION := 0.5
const SLIDE_DURATION := 0.4
const LANE_LERP_SPEED := 12.0
const SWIPE_MIN_DISTANCE := 40.0
const TRAIL_INTERVAL := 0.05

var lane_xs: Array = []
var lane: int = 1
var target_x: float = 0.0
var is_jumping: bool = false
var is_sliding: bool = false
var run_speed: float = 400.0
var is_alpha: bool = false
var controls_reversed: bool = false # Level 10: lane + jump/slide remapped

# Shop Rework power-ups (.todo.md) - purely visual state pushed by main.gd.
var is_overclock: bool = false
var magnet_radius: float = 0.0
var shield_owned: bool = false
var shield_ready: bool = false
var shield_cd_ratio: float = 0.0 # 0..1 while recharging, ignored once ready

var _trail_t: float = 0.0

var _jump_t: float = 0.0
var _slide_t: float = 0.0
var _bob_t: float = 0.0
var _base_y: float = 0.0
var _visual: Node2D
var _sprite: Sprite2D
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
	# scaling/rotating IT (not the sprite directly) pivots naturally around
	# the feet for the slide-squash and lane-lean effects below.
	_visual = Node2D.new()
	add_child(_visual)

	_sprite = Sprite2D.new()
	_sprite.texture = load("res://assets/sprites/runner.png")
	_sprite.centered = false
	_sprite.position = Vector2(-32, -100)
	_visual.add_child(_sprite)

func set_controls_reversed(active: bool) -> void:
	controls_reversed = active

func set_alpha(active: bool) -> void:
	is_alpha = active
	_update_modulate()

## Overclock Shift (.todo.md Shop Rework): orange tint while active, loses
## out to Alpha Life's gold tint if both are somehow active at once.
func set_overclock(active: bool) -> void:
	if is_overclock == active:
		return
	is_overclock = active
	_update_modulate()

func _update_modulate() -> void:
	if is_alpha:
		_sprite.modulate = Color(1.7, 1.35, 0.4)
	elif is_overclock:
		_sprite.modulate = Color(1.6, 1.0, 0.4)
	else:
		_sprite.modulate = Color(1, 1, 1)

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

func move_lane(delta_lane: int) -> void:
	lane = clampi(lane + delta_lane, 0, lane_xs.size() - 1)
	target_x = lane_xs[lane]

func start_jump() -> void:
	if is_jumping or is_sliding:
		return
	is_jumping = true
	_jump_t = 0.0

func start_slide() -> void:
	if is_jumping or is_sliding:
		return
	is_sliding = true
	_slide_t = 0.0

func _process(delta: float) -> void:
	var lane_delta: float = target_x - position.x
	position.x = lerp(position.x, target_x, minf(1.0, LANE_LERP_SPEED * delta))

	if is_jumping:
		_jump_t += delta
		var progress: float = _jump_t / JUMP_DURATION
		position.y = _base_y - sin(progress * PI) * 90.0
		if _jump_t >= JUMP_DURATION:
			is_jumping = false
			position.y = _base_y
	else:
		position.y = _base_y

	# Idle run-cycle bob so standing-still-and-scrolling doesn't read as
	# static - frequency scales with run_speed so it visibly quickens as the
	# run speeds up. Suppressed during jump/slide so it doesn't fight those.
	var bob: float = 0.0
	if not is_jumping and not is_sliding:
		_bob_t += delta * (4.0 + run_speed / 150.0)
		bob = sin(_bob_t * TAU) * 5.0
	_visual.position.y = bob

	if is_sliding:
		_slide_t += delta
		# Squashes toward the feet (visual's own origin), reading as a crouch
		# without needing a second hand-drawn pose.
		_visual.scale.y = 0.55
		_visual.rotation = 0.0
		if _slide_t >= SLIDE_DURATION:
			is_sliding = false
	else:
		_visual.scale.y = 1.0
		# Leans into lane changes - fades to upright as the lerp catches up.
		_visual.rotation = clampf(lane_delta / 60.0, -1.0, 1.0) * 0.18

	if is_alpha:
		_trail_t += delta
		if _trail_t >= TRAIL_INTERVAL:
			_trail_t = 0.0
			_spawn_trail_ghost()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_LEFT, KEY_A:
				move_lane(1 if controls_reversed else -1)
			KEY_RIGHT, KEY_D:
				move_lane(-1 if controls_reversed else 1)
			KEY_UP, KEY_W, KEY_SPACE:
				if controls_reversed:
					start_slide()
				else:
					start_jump()
			KEY_DOWN, KEY_S:
				if controls_reversed:
					start_jump()
				else:
					start_slide()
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
		if controls_reversed:
			start_slide()
		else:
			start_jump()
	else:
		if controls_reversed:
			start_jump()
		else:
			start_slide()
