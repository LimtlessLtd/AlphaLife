class_name Hud
extends CanvasLayer

## Always-visible run stats. Pure display - main.gd pushes state in every
## frame via update_state(), this never reads game state itself.
var _aura_label: Label
var _combo_label: Label
var _stats_label: Label
var _last_combo: int = -1

func _ready() -> void:
	layer = 10

	var control := Control.new()
	control.set_anchors_preset(Control.PRESET_FULL_RECT)
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(control)

	_aura_label = Label.new()
	_aura_label.position = Vector2(20, 16)
	_aura_label.add_theme_font_size_override("font_size", 28)
	_aura_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.2))
	control.add_child(_aura_label)

	_combo_label = Label.new()
	_combo_label.position = Vector2(20, 52)
	_combo_label.add_theme_font_size_override("font_size", 20)
	_combo_label.add_theme_color_override("font_color", Color(1, 1, 1))
	control.add_child(_combo_label)

	_stats_label = Label.new()
	_stats_label.position = Vector2(20, 80)
	_stats_label.add_theme_font_size_override("font_size", 14)
	_stats_label.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85))
	control.add_child(_stats_label)

func update_state(aura: float, combo: int, best_combo: int, distance: int, fails: int, idle_rate: float) -> void:
	_aura_label.text = "AURA: %d" % int(aura)
	_stats_label.text = "Distance %dm    Fails: %d    +%.1f/s idle" % [distance, fails, idle_rate]

	if combo != _last_combo:
		_last_combo = combo
		_combo_label.add_theme_color_override("font_color", _combo_color(combo))
		if combo > 0:
			_punch(_combo_label)
	_combo_label.text = "COMBO x%d (best %d)" % [combo, best_combo]

func _combo_color(combo: int) -> Color:
	# White -> yellow -> hot pink as combo climbs, so the counter itself
	# visibly escalates instead of sitting there as flat text forever.
	var t: float = clampf(combo / 25.0, 0.0, 1.0)
	if t < 0.5:
		return Color(1, 1, 1).lerp(Color(1, 0.85, 0.1), t * 2.0)
	return Color(1, 0.85, 0.1).lerp(Color(1, 0.15, 0.55), (t - 0.5) * 2.0)

func _punch(label: Label) -> void:
	label.pivot_offset = label.get_minimum_size() / 2.0
	label.scale = Vector2(1.5, 1.5)
	var tween := create_tween()
	tween.tween_property(label, "scale", Vector2(1.0, 1.0), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
