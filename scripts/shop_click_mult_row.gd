class_name ShopClickMultRow
extends VBoxContainer

## More cookie-clicker depth (.todo.md) - Click Multiplier, a permanent
## stackable upgrade for the tap-the-runner "clicker" half of the game
## (everything else in POWER-UPS only ever scaled the idle half). Same
## single-section shape as ShopAlphaRow/ShopPrestigeRow since it's one fixed
## upgrade, not N items from a shared data table.

var shop: ShopOverlay = null

var _status_label: Label
var _action_button: Button

func setup(p_shop: ShopOverlay) -> void:
	shop = p_shop

	var header := Label.new()
	header.text = "CLICK MULTIPLIER"
	header.add_theme_font_size_override("font_size", 14)
	header.add_theme_color_override("font_color", Color(1.0, 0.65, 0.95))
	add_child(header)

	var flavor := Label.new()
	flavor.text = "Raises how much tapping/clicking the runner directly is worth. Stacks forever, same cost curve as Generators."
	flavor.autowrap_mode = TextServer.AUTOWRAP_WORD
	flavor.add_theme_font_size_override("font_size", 10)
	flavor.add_theme_color_override("font_color", Color(0.7, 0.7, 0.78))
	add_child(flavor)

	_status_label = Label.new()
	_status_label.add_theme_font_size_override("font_size", 10)
	_status_label.add_theme_color_override("font_color", Color(0.6, 0.9, 1.0))
	add_child(_status_label)

	_action_button = Button.new()
	_action_button.pressed.connect(func(): shop.main.buy_click_mult())
	add_child(_action_button)

	refresh()

func refresh() -> void:
	var main = shop.main
	_status_label.text = "Lv.%d - +%.2f per tap" % [main.click_mult_owned, main.tap_bonus()]
	_action_button.text = "UPGRADE (%s)" % NumberFormat.compact(main.click_mult_cost())
	_action_button.disabled = not main.can_afford_click_mult()
