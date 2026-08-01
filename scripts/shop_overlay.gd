class_name ShopOverlay
extends CanvasLayer

## Non-blocking shop panel. Toggling it never touches get_tree().paused -
## the runner keeps scrolling and generators keep ticking underneath.
## Shop Rework (.todo.md): tabs (GENERATORS/DEFENDERS/POWER-UPS/ALPHA/PRESTIGE)
## since each category's row behaves differently (buy-and-stack, count+tier,
## tiered/consumable/unlock, one-shot reset) rather than one flat
## Generators.LIST-only list.
var main = null

const TAB_NAMES := ["GENERATORS", "DEFENDERS", "POWER-UPS", "ALPHA", "PRESTIGE"]

var _panel: PanelContainer
var _toggle: Button
var _tab_buttons: Array = []
var _tab_lists: Array = []
var _generator_rows: Array = []
var _defender_rows: Array = []
var _powerup_rows: Array = []
var _click_mult_row: ShopClickMultRow = null
var _alpha_row: ShopAlphaRow = null
var _prestige_row: ShopPrestigeRow = null
var _open: bool = false
var _active_tab: int = 0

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
	_panel.custom_minimum_size = Vector2(360, 0)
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
	header.text = "AURA SHOP"
	header.add_theme_font_size_override("font_size", 13)
	header.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	outer.add_child(header)

	var tab_row := HBoxContainer.new()
	outer.add_child(tab_row)
	for i in range(TAB_NAMES.size()):
		var btn := Button.new()
		btn.text = TAB_NAMES[i]
		btn.add_theme_font_size_override("font_size", 11)
		btn.pressed.connect(_on_tab_pressed.bind(i))
		tab_row.add_child(btn)
		_tab_buttons.append(btn)

	var scroller := ScrollContainer.new()
	scroller.custom_minimum_size = Vector2(0, 380)
	outer.add_child(scroller)

	var page_root := VBoxContainer.new()
	scroller.add_child(page_root)

	var gen_list := VBoxContainer.new()
	page_root.add_child(gen_list)
	var def_list := VBoxContainer.new()
	page_root.add_child(def_list)
	var pu_list := VBoxContainer.new()
	page_root.add_child(pu_list)
	var alpha_list := VBoxContainer.new()
	page_root.add_child(alpha_list)
	var prestige_list := VBoxContainer.new()
	page_root.add_child(prestige_list)
	_tab_lists = [gen_list, def_list, pu_list, alpha_list, prestige_list]

	for i in range(Generators.LIST.size()):
		var row := ShopItemRow.new()
		row.setup(i, self)
		gen_list.add_child(row)
		_generator_rows.append(row)

	for i in range(Defenders.LIST.size()):
		var d_row := ShopDefenderRow.new()
		d_row.setup(i, self)
		def_list.add_child(d_row)
		_defender_rows.append(d_row)

	for i in range(PowerUps.LIST.size()):
		var p_row := ShopPowerupRow.new()
		p_row.setup(i, self)
		pu_list.add_child(p_row)
		_powerup_rows.append(p_row)

	_click_mult_row = ShopClickMultRow.new()
	_click_mult_row.setup(self)
	pu_list.add_child(_click_mult_row)

	_alpha_row = ShopAlphaRow.new()
	_alpha_row.setup(self)
	alpha_list.add_child(_alpha_row)

	_prestige_row = ShopPrestigeRow.new()
	_prestige_row.setup(self)
	prestige_list.add_child(_prestige_row)

	_set_active_tab(0)

func _set_active_tab(index: int) -> void:
	_active_tab = index
	for i in range(_tab_lists.size()):
		_tab_lists[i].visible = (i == index)
	for i in range(_tab_buttons.size()):
		_tab_buttons[i].modulate = Color(1, 1, 1) if i == index else Color(0.6, 0.6, 0.6)

func _on_tab_pressed(index: int) -> void:
	SFX.play_ui_toggle()
	_set_active_tab(index)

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
	for i in range(Defenders.LIST.size()):
		if main.can_afford_defender_count(i) or main.can_afford_defender_tier(i):
			return true
	if main.can_afford_magnet() or main.can_afford_combo_shield():
		return true
	if main.can_afford_consumable("overclock_shift") or main.can_afford_consumable("golden_touch"):
		return true
	if main.can_afford_click_mult():
		return true
	if main.can_afford_alpha_battery() or main.can_afford_alpha_generator() or main.can_afford_alpha_overflow():
		return true
	if main.can_prestige():
		return true
	return false

func refresh() -> void:
	for row in _generator_rows:
		row.refresh()
	for row in _defender_rows:
		row.refresh()
	for row in _powerup_rows:
		row.refresh()
	if _click_mult_row != null:
		_click_mult_row.refresh()
	if _alpha_row != null:
		_alpha_row.refresh()
	if _prestige_row != null:
		_prestige_row.refresh()
