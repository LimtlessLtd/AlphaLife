class_name RunnerObstacle
extends RunnerEntity

## LOW obstacles must be jumped over. HIGH obstacles must be slid under.
## Spawner owns hit-resolution; this node is just the visual + data holder.
enum Kind { LOW, HIGH }

var kind: int = Kind.LOW

var _shape: Sprite2D

func _ready() -> void:
	_shape = Sprite2D.new()
	_shape.centered = false
	var label_y: float
	if kind == Kind.LOW:
		_shape.texture = load("res://assets/sprites/obstacle_low.svg")
		_shape.position = Vector2(-35, 0)
		label_y = -16
	else:
		_shape.texture = load("res://assets/sprites/obstacle_high.svg")
		_shape.position = Vector2(-35, -80)
		label_y = -96
	add_child(_shape)

	var label := Label.new()
	label.text = "JUMP" if kind == Kind.LOW else "SLIDE"
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_font_size_override("font_size", 12)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.position = Vector2(-18, label_y)
	add_child(label)

	# Warning pulse - brighter/darker so incoming obstacles read as urgent
	# instead of a static block, especially at the higher run speeds.
	var tween := create_tween()
	tween.set_loops()
	tween.tween_property(_shape, "modulate", Color(1.6, 1.6, 1.6), 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_shape, "modulate", Color(1, 1, 1), 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
