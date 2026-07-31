class_name RunnerPickup
extends RunnerEntity

## A collectible Aura coin. Spawner owns hit-resolution; this node is just
## the visual + data holder.
var amount: float = 1.0

func _ready() -> void:
	var shape := Sprite2D.new()
	shape.texture = load("res://assets/sprites/pickup_aura.svg")
	shape.centered = true
	add_child(shape)

	# Breathing pulse so pickups read as "grab me" rather than sitting flat.
	var tween := create_tween()
	tween.set_loops()
	tween.tween_property(shape, "scale", Vector2(1.2, 1.2), 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(shape, "scale", Vector2(1.0, 1.0), 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
