class_name FloatingText
extends Node2D

## A "+1 RIZZ" style label that floats up and fades. Spawned per pickup/combo
## event by main.gd's spawn_floating_text(), queue_frees itself when done.
func setup(text: String, world_pos: Vector2, color: Color) -> void:
	position = world_pos

	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_color", color)
	label.position = Vector2(-40, -10)
	add_child(label)

	var tween := create_tween()
	tween.tween_property(self, "position:y", position.y - 70.0, 0.8)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.8)
	tween.tween_callback(queue_free)
