class_name LevelResultCard
extends CanvasLayer

## Between-level celebration/retry card - extends big_slam.gd's punch-in
## pattern into something that holds on screen (rather than auto-fading)
## until the player taps to continue, since a level result needs to be read
## and acted on, not just flashed past like a combo-milestone slam.

signal continue_pressed

var _root: Control
var _title_label: Label
var _badge_label: Label
var _prompt_label: Label
var _active: bool = false
var _t: float = 0.0

func _ready() -> void:
	layer = 60

	var vp_size: Vector2 = get_viewport().get_visible_rect().size

	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.visible = false
	add_child(_root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.55)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)

	_title_label = Label.new()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 72)
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_label.position = Vector2(0, vp_size.y * 0.3)
	_title_label.size = Vector2(vp_size.x, 90)
	_title_label.pivot_offset = Vector2(vp_size.x / 2.0, 45)
	_root.add_child(_title_label)

	_badge_label = Label.new()
	_badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_badge_label.add_theme_font_size_override("font_size", 26)
	_badge_label.add_theme_color_override("font_color", Color(1, 1, 1))
	_badge_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge_label.position = Vector2(0, vp_size.y * 0.3 + 100)
	_badge_label.size = Vector2(vp_size.x, 40)
	_root.add_child(_badge_label)

	_prompt_label = Label.new()
	_prompt_label.text = "TAP / CLICK / PRESS ANY KEY TO CONTINUE"
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_font_size_override("font_size", 22)
	_prompt_label.add_theme_color_override("font_color", Color(1, 1, 1))
	_prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_label.position = Vector2(0, vp_size.y * 0.65)
	_prompt_label.size = Vector2(vp_size.x, 34)
	_root.add_child(_prompt_label)

func show_result(won: bool, level_name: String, badge_text: String, accent: Color) -> void:
	_active = false # ignore input during the entrance beat
	_root.visible = true
	_title_label.text = "LEVEL CLEAR" if won else "LEVEL FAILED"
	_title_label.add_theme_color_override("font_color", accent)
	_title_label.scale = Vector2(2.2, 2.2)
	_title_label.modulate = Color(accent, 0.0)
	_badge_label.text = (level_name + " - " + badge_text) if won else (level_name + " - " + badge_text)
	_prompt_label.modulate.a = 0.0

	var tween := create_tween()
	tween.tween_property(_title_label, "scale", Vector2(1.0, 1.0), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_title_label, "modulate:a", 1.0, 0.15)
	tween.tween_interval(0.2)
	tween.tween_property(_prompt_label, "modulate:a", 1.0, 0.3)
	tween.tween_callback(func(): _active = true)

func _process(delta: float) -> void:
	if not _root.visible:
		return
	_t += delta
	_prompt_label.modulate.a = 0.5 + sin(_t * 3.2) * 0.5

func _unhandled_input(event: InputEvent) -> void:
	if not _active:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		_confirm()
	elif event is InputEventMouseButton and event.pressed:
		_confirm()
	elif event is InputEventScreenTouch and event.pressed:
		_confirm()

func _confirm() -> void:
	_active = false
	_root.visible = false
	continue_pressed.emit()
