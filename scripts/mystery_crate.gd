class_name MysteryCrate
extends Node2D

## Mystery Crate (.todo.md More on-screen interactive chaos) - a rare lane
## pickup that's always a reward and resolved by tapping (not auto-collected
## by lane-crossing like RunnerPickup, and not screen-wide/dodgeable like
## FallingDrop). Spawner owns spawn timing/tap-hit-testing/lifetime in its
## own _active_crates array (mirrors FallingDrop's shape) rather than the
## shared obstacle/pickup _active/_resolve() pipeline, since crates skip
## that pipeline's auto-resolve-on-lane-cross behavior entirely.

var resolved: bool = false
var _shape: Sprite2D

func _ready() -> void:
	_shape = Sprite2D.new()
	_shape.texture = load("res://assets/sprites/pickup_crate.png")
	_shape.centered = true
	add_child(_shape)

	# Bigger, slower breathing pulse than a normal coin plus a lazy spin, so
	# it reads as "special" against the plain pickup stream around it.
	var pulse := create_tween()
	pulse.set_loops()
	pulse.tween_property(_shape, "scale", Vector2(1.25, 1.25), 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	pulse.tween_property(_shape, "scale", Vector2(1.0, 1.0), 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var spin := create_tween()
	spin.set_loops()
	spin.tween_property(_shape, "rotation", TAU, 3.0).set_trans(Tween.TRANS_LINEAR)

## Tapped open - main.gd's spawner.crate_opened handler rolls the reward.
func resolve() -> void:
	if resolved:
		return
	resolved = true
	var tween := create_tween()
	tween.tween_property(self, "scale", scale * 1.8, 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.2)
	tween.tween_callback(queue_free)
