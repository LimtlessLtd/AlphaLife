class_name FloatingText
extends Node2D

## A "+1 RIZZ" style label that floats up and fades. Spawned per pickup/combo
## event by main.gd's spawn_floating_text(), queue_frees itself when done.
func setup(text: String, world_pos: Vector2, color: Color) -> void:
	# Random size/rotation/drift jitter per spawn so a wall of "+RIZZ"s never
	# reads as a uniform, repeated stamp - part of the general chaos pass.
	position = world_pos + Vector2(randf_range(-14.0, 14.0), 0)
	rotation_degrees = randf_range(-14.0, 14.0)

	var jitter: float = randf_range(0.8, 1.4)
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", int(22 * jitter))
	label.add_theme_color_override("font_color", color)
	label.position = Vector2(-40, -10)
	add_child(label)

	var drift_x: float = randf_range(-30.0, 30.0)
	var tween := create_tween()
	tween.tween_property(self, "position", position + Vector2(drift_x, -70.0), 0.8)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.8)
	tween.tween_callback(queue_free)
