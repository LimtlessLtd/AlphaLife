class_name ShopDefenderRow
extends VBoxContainer

## Shop Rework (.todo.md) - a Defenders.LIST row. Two independent buttons
## since Count and Tier are separate purchases: ADD stacks another companion
## at the current tier, UPGRADE raises every owned copy's tier at once.

var index: int = -1
var shop: ShopOverlay = null

var _name_label: Label
var _flavor_label: Label
var _status_label: Label
var _add_button: Button
var _upgrade_button: Button

func setup(p_index: int, p_shop: ShopOverlay) -> void:
	index = p_index
	shop = p_shop
	var def: Dictionary = Defenders.LIST[index]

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

	var btn_row := HBoxContainer.new()
	add_child(btn_row)

	_add_button = Button.new()
	_add_button.pressed.connect(_on_add_pressed)
	btn_row.add_child(_add_button)

	_upgrade_button = Button.new()
	_upgrade_button.pressed.connect(_on_upgrade_pressed)
	btn_row.add_child(_upgrade_button)

	add_child(HSeparator.new())

	refresh()

func refresh() -> void:
	var def: Dictionary = Defenders.LIST[index]
	var main = shop.main
	var count: int = int(main.owned_defenders.get(def.id, 0))
	var tier: int = int(main.defender_tier.get(def.id, 0))
	_name_label.text = "%s (x%d)" % [def.name, count]

	if count == 0:
		_status_label.text = "not deployed"
		_add_button.text = "BUY (%s)" % NumberFormat.compact(Defenders.count_cost_for(index, 0))
		_add_button.disabled = not main.can_afford_defender_count(index)
		_upgrade_button.visible = false
	else:
		_status_label.text = "Tier %d/%d - 1 per %ds each" % [tier, def.tiers.size(), int(Defenders.cooldown_for(index, tier))]
		_add_button.text = "ADD (%s)" % NumberFormat.compact(Defenders.count_cost_for(index, count))
		_add_button.disabled = not main.can_afford_defender_count(index)
		_upgrade_button.visible = true
		if tier >= def.tiers.size():
			_upgrade_button.text = "MAX TIER"
			_upgrade_button.disabled = true
		else:
			_upgrade_button.text = "UPGRADE (%s)" % NumberFormat.compact(Defenders.tier_cost_for(index, tier))
			_upgrade_button.disabled = not main.can_afford_defender_tier(index)

func _on_add_pressed() -> void:
	shop.main.buy_defender(index)

func _on_upgrade_pressed() -> void:
	shop.main.buy_defender_tier(index)
