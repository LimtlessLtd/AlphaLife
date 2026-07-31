class_name BigSlam
extends CanvasLayer

## The "big over-the-top phrase slams across the screen" reaction called for
## fail/combo-milestone moments - huge bold text that punches in oversized
## and settles, then fades. Deliberately louder and more disruptive than
## Toast (which stays a small, calm banner for achievements).

var _label: Label

func _ready() -> void:
	layer = 55

	var vp_size: Vector2 = get_viewport().get_visible_rect().size

	_label = Label.new()
	_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 84)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.pivot_offset = vp_size / 2.0
	_label.modulate.a = 0.0
	add_child(_label)

func slam(text: String, color: Color) -> void:
	_label.text = text
	_label.add_theme_color_override("font_color", color)
	_label.scale = Vector2(2.4, 2.4)
	_label.modulate = Color(color, 0.0)
	_label.rotation_degrees = randf_range(-6.0, 6.0)

	var tween := create_tween()
	tween.tween_property(_label, "scale", Vector2(1.0, 1.0), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_label, "modulate:a", 1.0, 0.06)
	tween.tween_interval(0.45)
	tween.tween_property(_label, "modulate:a", 0.0, 0.3)
