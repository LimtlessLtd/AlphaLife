class_name Toast
extends CanvasLayer

## Achievement/fail-phrase banners. Purely additive overlay - never pauses
## or blocks the still-running game underneath.
var _list: VBoxContainer

func _ready() -> void:
	layer = 30

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_TOP_WIDE)
	# Dropped below the top HUD band (hud.gd's currency/combo readout and
	# ALPHA LIFE meter both live in roughly y=14-56) into the natural gap
	# just above where SHOP/MENU sit - a wide toast used to stretch
	# edge-to-edge right over the top HUD corners.
	root.offset_top = 110.0
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_list = VBoxContainer.new()
	_list.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_list.alignment = BoxContainer.ALIGNMENT_CENTER
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_list)

func show_toast(text: String, color: Color) -> void:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 24)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(label)

	_list.add_child(panel)
	panel.modulate.a = 0.0

	var tween := panel.create_tween()
	tween.tween_property(panel, "modulate:a", 1.0, 0.15)
	tween.tween_interval(1.0)
	tween.tween_property(panel, "modulate:a", 0.0, 0.4)
	tween.tween_callback(panel.queue_free)
