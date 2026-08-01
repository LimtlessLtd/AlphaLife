class_name SpaceRunner
extends Node2D

## Secret Level 13 - Space World's free-flight player character (.todo.md
## Secret Level 13 - "Free-flight movement (not lane-locked)"). No lanes, no
## jump - continuously lerps toward wherever the pointer (mouse or touch;
## Godot's default touch-emulates-mouse setting makes both read the same
## here) currently is, clamped inside the play area. This is a genuinely
## different movement script, not a retrofit of runner.gd's lane math.
##
## space_world.gd stores this under a field literally named `runner` (not
## `ship`) purely so FailFeedback.trigger()'s duck-typed
## `main.runner.global_position` call works completely unmodified - the
## exact same "you failed" juice every other level/endless mode already
## uses, no reason to fork it for one scene.

const LERP_SPEED := 9.0
const MARGIN := 40.0
const TOP_MARGIN := 110.0
const BOTTOM_MARGIN := 90.0

var target: Vector2 = Vector2.ZERO

var _play_rect: Rect2 = Rect2()
var _sprite: Sprite2D

func setup(vp_size: Vector2) -> void:
	position = vp_size / 2.0
	target = position
	_play_rect = Rect2(
		MARGIN, TOP_MARGIN,
		vp_size.x - MARGIN * 2.0, vp_size.y - TOP_MARGIN - BOTTOM_MARGIN,
	)

func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = load("res://assets/sprites/space_ship.png")
	_sprite.centered = true
	add_child(_sprite)

func set_target(pointer: Vector2) -> void:
	target = Vector2(
		clampf(pointer.x, _play_rect.position.x, _play_rect.position.x + _play_rect.size.x),
		clampf(pointer.y, _play_rect.position.y, _play_rect.position.y + _play_rect.size.y),
	)

func _process(delta: float) -> void:
	var prev: Vector2 = position
	position = position.lerp(target, minf(1.0, LERP_SPEED * delta))
	# Banks into its own movement direction - same "sell the motion" idea as
	# runner.gd's lane-lean, just steered by actual 2D velocity instead of a
	# discrete lane-change event.
	var vel: Vector2 = (position - prev) / maxf(delta, 0.0001)
	if vel.length() > 4.0:
		_sprite.rotation = clampf(vel.x / 500.0, -1.0, 1.0) * 0.35
