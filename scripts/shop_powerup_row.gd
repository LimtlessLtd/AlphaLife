class_name ShopPowerupRow
extends VBoxContainer

## Shop Rework (.todo.md) - a PowerUps.LIST row. Button label/behavior
## branches on `kind` since the three power-up shapes (tiered/consumable/
## unlock) don't share a single buy-and-stack model like Generators does.

var index: int = -1
var shop: ShopOverlay = null

var _name_label: Label
var _flavor_label: Label
var _status_label: Label
var _action_button: Button

func setup(p_index: int, p_shop: ShopOverlay) -> void:
	index = p_index
	shop = p_shop
	var def: Dictionary = PowerUps.LIST[index]

	var top := HBoxContainer.new()
	add_child(top)

	var icon := TextureRect.new()
	icon.texture = load(def.icon)
	icon.custom_minimum_size = Vector2(36, 36)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	top.add_child(icon)

	var text_col := VBoxContainer.new()
	text_col.custom_minimum_size = Vector2(150, 0)
	top.add_child(text_col)

	_name_label = Label.new()
	_name_label.text = def.name
	_name_label.add_theme_font_size_override("font_size", 14)
	text_col.add_child(_name_label)

	_flavor_label = Label.new()
	_flavor_label.text = def.flavor
	_flavor_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_flavor_label.add_theme_font_size_override("font_size", 10)
	_flavor_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.78))
	text_col.add_child(_flavor_label)

	_status_label = Label.new()
	_status_label.add_theme_font_size_override("font_size", 10)
	_status_label.add_theme_color_override("font_color", Color(0.6, 0.9, 1.0))
	add_child(_status_label)

	_action_button = Button.new()
	_action_button.pressed.connect(_on_action_pressed)
	add_child(_action_button)

	add_child(HSeparator.new())

	refresh()

func refresh() -> void:
	var def: Dictionary = PowerUps.LIST[index]
	var main = shop.main
	match def.kind:
		"tiered":
			var tier: int = main.magnet_tier
			if tier >= def.tiers.size():
				_status_label.text = "MAX radius %d" % int(def.tiers[tier - 1].radius)
				_action_button.text = "MAX TIER"
				_action_button.disabled = true
			else:
				var radius_text: String = ("current radius %d - " % int(def.tiers[tier - 1].radius)) if tier > 0 else "not active - "
				_status_label.text = "%stier %d/%d" % [radius_text, tier, def.tiers.size()]
				_action_button.text = ("UPGRADE (%s)" % NumberFormat.compact(def.tiers[tier].cost)) if tier > 0 else ("BUY (%s)" % NumberFormat.compact(def.tiers[tier].cost))
				_action_button.disabled = not main.can_afford_magnet()
		"consumable":
			if not main.is_consumable_unlocked(def.id):
				_status_label.text = main.consumable_lock_hint(def.id)
				_action_button.text = "LOCKED"
				_action_button.disabled = true
			else:
				var remaining: float = main.get_consumable_remaining(def.id)
				_status_label.text = ("ACTIVE %.0fs left" % remaining) if remaining > 0.0 else "inactive"
				_action_button.text = "ACTIVATE (%s)" % NumberFormat.compact(def.cost)
				_action_button.disabled = not main.can_afford_consumable(def.id)
		"unlock":
			if not main.combo_shield_owned:
				_status_label.text = "not owned"
				_action_button.text = "BUY (%s)" % NumberFormat.compact(def.cost)
				_action_button.disabled = not main.can_afford_combo_shield()
			else:
				_status_label.text = "READY" if main.combo_shield_status_ready() else "recharging..."
				_action_button.text = "OWNED"
				_action_button.disabled = true

func _on_action_pressed() -> void:
	var def: Dictionary = PowerUps.LIST[index]
	match def.kind:
		"tiered":
			shop.main.buy_magnet_tier()
		"consumable":
			shop.main.activate_consumable(def.id)
		"unlock":
			shop.main.buy_combo_shield()
