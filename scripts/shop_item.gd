class_name ShopItemRow
extends HBoxContainer

var index: int = -1
var shop: ShopOverlay = null

var _name_label: Label
var _flavor_label: Label
var _cost_label: Label
var _buy_button: Button

func setup(p_index: int, p_shop: ShopOverlay) -> void:
	index = p_index
	shop = p_shop

	var def: Dictionary = Generators.LIST[index]

	var icon := TextureRect.new()
	icon.texture = load(def.icon)
	icon.custom_minimum_size = Vector2(36, 36)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(icon)

	var text_col := VBoxContainer.new()
	text_col.custom_minimum_size = Vector2(190, 0)
	add_child(text_col)

	_name_label = Label.new()
	_name_label.add_theme_font_size_override("font_size", 14)
	text_col.add_child(_name_label)

	_flavor_label = Label.new()
	_flavor_label.text = def.flavor
	_flavor_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_flavor_label.add_theme_font_size_override("font_size", 10)
	_flavor_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.78))
	text_col.add_child(_flavor_label)

	_cost_label = Label.new()
	_cost_label.custom_minimum_size = Vector2(56, 0)
	_cost_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_cost_label)

	_buy_button = Button.new()
	_buy_button.text = "BUY"
	_buy_button.pressed.connect(_on_buy_pressed)
	add_child(_buy_button)

	refresh()

func refresh() -> void:
	var def: Dictionary = Generators.LIST[index]
	var main = shop.main
	var count: int = int(main.owned.get(def.id, 0))
	var cost: float = Generators.cost_for(index, count)
	_name_label.text = "%s (x%d)" % [def.name, count]
	if not main.is_generator_unlocked(index):
		_cost_label.text = "LOCKED"
		_flavor_label.text = main.generator_lock_hint(index)
		_buy_button.text = "LOCKED"
		_buy_button.disabled = true
	else:
		_cost_label.text = NumberFormat.compact(cost)
		_flavor_label.text = def.flavor
		_buy_button.text = "BUY"
		_buy_button.disabled = not main.can_afford(index)

func _on_buy_pressed() -> void:
	shop.main.buy_generator(index)
