class_name BonusTarget
extends Node2D

## Bonus Targets (.todo.md More on-screen interactive chaos) - a short-
## lived off-lane clickable icon with a visible shrinking ring timer.
## main.gd owns spawn timing/positioning and tap-hit-testing (reuses
## Runner.tapped -> _on_runner_tapped(), the same pipeline every other tap
## resolution already goes through) - this node is just the visual +
## countdown ring, stationary in screen space for its whole lifetime
## (parented under `world`, but nothing ever moves its position, unlike
## lane obstacles/pickups which get position.y advanced every frame).

var window: float = 2.5
var resolved: bool = false
var _remaining: float = 2.5
var _icon: Sprite2D
var _radius: float = 30.0

func _ready() -> void:
	_remaining = window

	_icon = Sprite2D.new()
	_icon.texture = load("res://assets/sprites/pickup_bonus_target.png")
	_icon.centered = true
	add_child(_icon)

	var pulse := create_tween()
	pulse.set_loops()
	pulse.tween_property(_icon, "scale", Vector2(1.15, 1.15), 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	pulse.tween_property(_icon, "scale", Vector2(1.0, 1.0), 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _process(delta: float) -> void:
	if resolved:
		return
	_remaining = maxf(0.0, _remaining - delta)
	queue_redraw()

func _draw() -> void:
	var ratio: float = _remaining / window
	var col: Color = Color(0.3, 1.0, 0.9, 0.9).lerp(Color(1.0, 0.3, 0.3, 0.9), 1.0 - ratio)
	draw_arc(Vector2.ZERO, _radius, -PI / 2.0, -PI / 2.0 + TAU * ratio, 48, col, 4.0)

func is_expired() -> bool:
	return not resolved and _remaining <= 0.0

## Successfully tapped in time.
func resolve_hit() -> void:
	if resolved:
		return
	resolved = true
	var tween := create_tween()
	tween.tween_property(self, "scale", scale * 1.6, 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.18)
	tween.tween_callback(queue_free)

## Timer ran out untapped - no penalty (never lose points), just a plainer
## fade so a miss reads differently from a hit.
func resolve_miss() -> void:
	if resolved:
		return
	resolved = true
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
	tween.tween_callback(queue_free)
