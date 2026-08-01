class_name ShopAlphaRow
extends VBoxContainer

## Endgame chaos ceiling (.todo.md) - the shop's ALPHA tab. Three purely
## Aura-gated upgrades feeding Alpha Life: Battery (duration), Generator
## (charge rate + a small passive trickle), and Overflow (capstone - lets
## the meter keep charging DURING Alpha Life itself, chaining activations
## back to back). Modeled on ShopPrestigeRow's single-section shape (three
## of them, not a LIST loop) since these are 3 fixed, uniquely-behaving
## upgrades, not N items from a shared data table like Generators/Defenders/
## Power-ups.

var shop: ShopOverlay = null

var _battery_status: Label
var _battery_button: Button
var _generator_status: Label
var _generator_button: Button
var _overflow_status: Label
var _overflow_button: Button

func setup(p_shop: ShopOverlay) -> void:
	shop = p_shop

	var battery := _build_section("ALPHA BATTERY", "Raises how long one Alpha Life activation lasts. Stacks forever - the Aura cost is the only real ceiling.")
	_battery_status = battery[0]
	_battery_button = battery[1]
	_battery_button.pressed.connect(func(): shop.main.buy_alpha_battery())

	add_child(HSeparator.new())

	var generator := _build_section("ALPHA GENERATOR", "Charges the Alpha meter faster per pickup/tap, plus a small passive trickle even between pickups.")
	_generator_status = generator[0]
	_generator_button = generator[1]
	_generator_button.pressed.connect(func(): shop.main.buy_alpha_generator())

	add_child(HSeparator.new())

	var overflow := _build_section("ALPHA OVERFLOW", "Capstone - the meter keeps charging DURING Alpha Life too, so a maxed run can chain activations and never really run out.")
	_overflow_status = overflow[0]
	_overflow_button = overflow[1]
	_overflow_button.pressed.connect(func(): shop.main.buy_alpha_overflow())

	refresh()

## Returns [status_label, action_button] for the caller to keep a reference to.
func _build_section(title: String, flavor: String) -> Array:
	var header := Label.new()
	header.text = title
	header.add_theme_font_size_override("font_size", 14)
	header.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	add_child(header)

	var flavor_label := Label.new()
	flavor_label.text = flavor
	flavor_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	flavor_label.add_theme_font_size_override("font_size", 10)
	flavor_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.78))
	add_child(flavor_label)

	var status := Label.new()
	status.add_theme_font_size_override("font_size", 10)
	status.add_theme_color_override("font_color", Color(0.6, 0.9, 1.0))
	add_child(status)

	var button := Button.new()
	add_child(button)

	return [status, button]

func refresh() -> void:
	var main = shop.main

	_battery_status.text = "Lv.%d - %.0fs duration" % [main.alpha_battery_owned, main.alpha_life_duration()]
	_battery_button.text = "UPGRADE (%s)" % NumberFormat.compact(main.alpha_battery_cost())
	_battery_button.disabled = not main.can_afford_alpha_battery()

	_generator_status.text = "Lv.%d - +%.2f meter/pickup" % [main.alpha_generator_owned, main.alpha_meter_per_award()]
	_generator_button.text = "UPGRADE (%s)" % NumberFormat.compact(main.alpha_generator_cost())
	_generator_button.disabled = not main.can_afford_alpha_generator()

	if main.alpha_overflow_owned:
		_overflow_status.text = "OWNED - meter never stops charging"
		_overflow_button.text = "OWNED"
		_overflow_button.disabled = true
	elif not main.alpha_overflow_unlocked():
		_overflow_status.text = "requires Battery + Generator Lv.%d" % main.ALPHA_OVERFLOW_MIN_LEVEL
		_overflow_button.text = "LOCKED"
		_overflow_button.disabled = true
	else:
		_overflow_status.text = "unlocked - one-time purchase"
		_overflow_button.text = "BUY (%s)" % NumberFormat.compact(main.ALPHA_OVERFLOW_COST)
		_overflow_button.disabled = not main.can_afford_alpha_overflow()
