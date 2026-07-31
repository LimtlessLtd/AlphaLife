class_name ShopPrestigeRow
extends VBoxContainer

## "Sigma Grindset Reset" (.todo.md Fresh Ideas / Core UX's resolved note) -
## the shop's PRESTIGE tab. Resets Aura + every owned Generator/Defender/
## Power-up for permanent Grindset Tokens, the one thing besides
## cleared_levels the trimmed save blob (main.gd._save()/_load()) persists
## across a full relaunch.

var shop: ShopOverlay = null

var _tokens_label: Label
var _bonus_label: Label
var _pending_label: Label
var _reset_button: Button

func setup(p_shop: ShopOverlay) -> void:
	shop = p_shop

	var header := Label.new()
	header.text = "SIGMA GRINDSET RESET"
	header.add_theme_font_size_override("font_size", 14)
	header.add_theme_color_override("font_color", Color(1.0, 0.75, 0.2))
	add_child(header)

	var flavor := Label.new()
	flavor.text = "Reset Aura + every owned Generator/Defender/Power-up for permanent Grindset Tokens - each token is +5% idle rate, forever, even across relaunches."
	flavor.autowrap_mode = TextServer.AUTOWRAP_WORD
	flavor.add_theme_font_size_override("font_size", 10)
	flavor.add_theme_color_override("font_color", Color(0.7, 0.7, 0.78))
	add_child(flavor)

	_tokens_label = Label.new()
	_tokens_label.add_theme_font_size_override("font_size", 12)
	add_child(_tokens_label)

	_bonus_label = Label.new()
	_bonus_label.add_theme_font_size_override("font_size", 12)
	add_child(_bonus_label)

	_pending_label = Label.new()
	_pending_label.add_theme_font_size_override("font_size", 12)
	_pending_label.add_theme_color_override("font_color", Color(0.6, 1.0, 0.75))
	add_child(_pending_label)

	_reset_button = Button.new()
	_reset_button.text = "REBIRTH"
	_reset_button.pressed.connect(_on_reset_pressed)
	add_child(_reset_button)

	refresh()

func refresh() -> void:
	var main = shop.main
	_tokens_label.text = "Grindset Tokens: %d" % main.grindset_tokens
	_bonus_label.text = "Current bonus: +%d%% idle rate" % int(main.grindset_tokens * main.GRINDSET_RATE_BONUS * 100.0)
	var pending: int = main.pending_grindset_tokens()
	_pending_label.text = "Resetting now grants +%d token%s" % [pending, "" if pending == 1 else "s"]
	_reset_button.disabled = not main.can_prestige()

func _on_reset_pressed() -> void:
	shop.main.prestige_reset()
