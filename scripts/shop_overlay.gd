class_name ShopOverlay
extends CanvasLayer

## Non-blocking shop panel. Toggling it never touches get_tree().paused -
## the runner keeps scrolling and generators keep ticking underneath.
var main = null

var _panel: PanelContainer
var _list: VBoxContainer
var _toggle: Button
var _rows: Array = []
var _open: bool = false

func _ready() -> void:
	layer = 20

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_toggle = Button.new()
	_toggle.text = "SHOP"
	_toggle.position = Vector2(20, 130)
	_toggle.size = Vector2(100, 44)
	_toggle.pivot_offset = Vector2(50, 22)
	_toggle.mouse_filter = Control.MOUSE_FILTER_STOP
	_toggle.add_theme_font_size_override("font_size", 18)
	_toggle.add_theme_color_override("font_color", Color(0.08, 0.25, 0.05))
	var toggle_style := StyleBoxFlat.new()
	toggle_style.bg_color = Color(0.55, 1.0, 0.4)
	toggle_style.set_corner_radius_all(10)
	_toggle.add_theme_stylebox_override("normal", toggle_style)
	_toggle.add_theme_stylebox_override("hover", toggle_style)
	_toggle.add_theme_stylebox_override("pressed", toggle_style)
	_toggle.pressed.connect(_toggle_open)
	root.add_child(_toggle)

	_panel = PanelContainer.new()
	_panel.position = Vector2(20, 182)
	_panel.custom_minimum_size = Vector2(340, 0)
	_panel.visible = false
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.08, 0.08, 0.12, 0.92)
	panel_style.border_color = Color(1.0, 0.85, 0.3, 0.6)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(8)
	panel_style.set_content_margin_all(10)
	_panel.add_theme_stylebox_override("panel", panel_style)
	root.add_child(_panel)

	var outer := VBoxContainer.new()
	_panel.add_child(outer)

	var header := Label.new()
	header.text = "AURA SHOP - idle generators (produce Aura/sec even mid-run)"
	header.autowrap_mode = TextServer.AUTOWRAP_WORD
	header.add_theme_font_size_override("font_size", 13)
	header.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	outer.add_child(header)

	_list = VBoxContainer.new()
	outer.add_child(_list)

	for i in range(Generators.LIST.size()):
		var row := ShopItemRow.new()
		row.setup(i, self)
		_list.add_child(row)
		_rows.append(row)

func _toggle_open() -> void:
	_open = not _open
	_panel.visible = _open
	SFX.play_ui_toggle()
	if _open:
		refresh()

func _process(_delta: float) -> void:
	# Aura keeps climbing (idle income + pickups) while this panel sits open,
	# so afford-state has to be re-checked continuously, not just at the
	# moment you opened it - otherwise every BUY button freezes as
	# permanently disabled/enabled from whatever it was when you clicked
	# SHOP, which reads as "the shop doesn't work."
	if _open:
		refresh()

	# Pulses the closed toggle button whenever something's affordable, so the
	# idle/shop layer nudges for attention instead of sitting as a easy-to-
	# forget corner button - it should feel like its own game running
	# alongside the runner, not a hidden menu.
	if not _open and main != null and _any_affordable():
		var pulse: float = 1.0 + sin(Time.get_ticks_msec() / 180.0) * 0.07
		_toggle.scale = Vector2(pulse, pulse)
	else:
		_toggle.scale = Vector2(1.0, 1.0)

func _any_affordable() -> bool:
	for i in range(Generators.LIST.size()):
		if main.can_afford(i):
			return true
	return false

func refresh() -> void:
	for row in _rows:
		row.refresh()
