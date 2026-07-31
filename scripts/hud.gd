class_name Hud
extends CanvasLayer

## Always-visible run stats. Pure display - main.gd pushes state in every
## frame via update_state(), this never reads game state itself.
var _aura_label: Label
var _combo_label: Label
var _stats_label: Label
var _no_gains_label: Label
var _alpha_label: Label
var _alpha_bar_bg: ColorRect
var _alpha_bar_fill: ColorRect
var _level_name_label: Label
var _level_resource_label: Label
var _level_goal_label: Label
var _boss_bar_bg: ColorRect
var _boss_bar_fill: ColorRect
var _boss_label: Label
var _last_combo: int = -1
var _last_paused: bool = false
var _last_alpha_active: bool = false

const ALPHA_BAR_WIDTH := 240.0

func _ready() -> void:
	layer = 10

	var vp_size: Vector2 = get_viewport().get_visible_rect().size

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

	_no_gains_label = Label.new()
	_no_gains_label.position = Vector2(150, 18)
	_no_gains_label.add_theme_font_size_override("font_size", 14)
	_no_gains_label.add_theme_color_override("font_color", Color(1.0, 0.4, 0.4))
	_no_gains_label.visible = false
	control.add_child(_no_gains_label)

	_alpha_label = Label.new()
	_alpha_label.add_theme_font_size_override("font_size", 20)
	_alpha_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	_alpha_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_alpha_label.position = Vector2(vp_size.x - ALPHA_BAR_WIDTH - 20, 16)
	_alpha_label.size = Vector2(ALPHA_BAR_WIDTH, 28)
	_alpha_label.visible = false
	control.add_child(_alpha_label)

	_alpha_bar_bg = ColorRect.new()
	_alpha_bar_bg.color = Color(1, 1, 1, 0.15)
	_alpha_bar_bg.position = Vector2(vp_size.x - ALPHA_BAR_WIDTH - 20, 46)
	_alpha_bar_bg.size = Vector2(ALPHA_BAR_WIDTH, 10)
	_alpha_bar_bg.visible = false
	control.add_child(_alpha_bar_bg)

	_alpha_bar_fill = ColorRect.new()
	_alpha_bar_fill.color = Color(1.0, 0.85, 0.2)
	_alpha_bar_fill.position = Vector2(vp_size.x - ALPHA_BAR_WIDTH - 20, 46)
	_alpha_bar_fill.size = Vector2(0, 10)
	control.add_child(_alpha_bar_fill)

	var level_center: float = vp_size.x / 2.0

	_level_name_label = Label.new()
	_level_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_level_name_label.add_theme_font_size_override("font_size", 18)
	_level_name_label.position = Vector2(level_center - 220, 14)
	_level_name_label.size = Vector2(440, 24)
	_level_name_label.visible = false
	control.add_child(_level_name_label)

	_level_resource_label = Label.new()
	_level_resource_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_level_resource_label.add_theme_font_size_override("font_size", 15)
	_level_resource_label.add_theme_color_override("font_color", Color(0.9, 0.9, 0.95))
	_level_resource_label.position = Vector2(level_center - 220, 38)
	_level_resource_label.size = Vector2(440, 20)
	_level_resource_label.visible = false
	control.add_child(_level_resource_label)

	_level_goal_label = Label.new()
	_level_goal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_level_goal_label.add_theme_font_size_override("font_size", 14)
	_level_goal_label.add_theme_color_override("font_color", Color(0.8, 0.85, 0.9))
	_level_goal_label.position = Vector2(level_center - 220, 58)
	_level_goal_label.size = Vector2(440, 20)
	_level_goal_label.visible = false
	control.add_child(_level_goal_label)

	_boss_label = Label.new()
	_boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_label.add_theme_font_size_override("font_size", 14)
	_boss_label.add_theme_color_override("font_color", Color(1.0, 0.4, 0.4))
	_boss_label.position = Vector2(level_center - 160, 82)
	_boss_label.size = Vector2(320, 18)
	_boss_label.visible = false
	control.add_child(_boss_label)

	_boss_bar_bg = ColorRect.new()
	_boss_bar_bg.color = Color(1, 1, 1, 0.15)
	_boss_bar_bg.position = Vector2(level_center - 160, 100)
	_boss_bar_bg.size = Vector2(320, 12)
	_boss_bar_bg.visible = false
	control.add_child(_boss_bar_bg)

	_boss_bar_fill = ColorRect.new()
	_boss_bar_fill.color = Color(1.0, 0.3, 0.3)
	_boss_bar_fill.position = Vector2(level_center - 160, 100)
	_boss_bar_fill.size = Vector2(320, 12)
	_boss_bar_fill.visible = false
	control.add_child(_boss_bar_fill)

func update_state(aura: float, combo: int, best_combo: int, distance: int, fails: int, idle_rate: float, gains_paused: bool = false) -> void:
	_aura_label.text = "AURA: %d" % int(aura)
	_aura_label.modulate = Color(1, 1, 1, 0.5) if gains_paused else Color(1, 1, 1, 1)
	_stats_label.text = "Distance %dm    Fails: %d    +%.1f/s idle" % [distance, fails, idle_rate]

	_no_gains_label.visible = gains_paused
	if gains_paused:
		_no_gains_label.text = "NO GAINS"
	if gains_paused != _last_paused:
		_last_paused = gains_paused
		if gains_paused:
			_punch(_no_gains_label)

	if combo != _last_combo:
		_last_combo = combo
		_combo_label.add_theme_color_override("font_color", _combo_color(combo))
		if combo > 0:
			_punch(_combo_label)
	_combo_label.text = "COMBO x%d (best %d)" % [combo, best_combo]

## Overclock Shift (.todo.md Shop Rework) - tints the Aura number itself
## orange for the duration, on top of the runner's own glow.
func set_overclock(active: bool) -> void:
	_aura_label.add_theme_color_override("font_color", Color(1.0, 0.6, 0.15) if active else Color(1.0, 0.9, 0.2))

func update_alpha(meter: float, active: bool, time_left: float, duration: float) -> void:
	_alpha_bar_bg.visible = active or meter > 0.0
	_alpha_bar_fill.visible = _alpha_bar_bg.visible
	if active:
		_alpha_label.visible = true
		_alpha_label.text = "ALPHA LIFE %.1fs" % time_left
		_alpha_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
		var pulse: float = 1.0 + sin(Time.get_ticks_msec() / 90.0) * 0.08
		_alpha_label.scale = Vector2(pulse, pulse)
		_alpha_bar_fill.color = Color(1.0, 0.85, 0.2)
		_alpha_bar_fill.size.x = ALPHA_BAR_WIDTH * clampf(time_left / duration, 0.0, 1.0)
		if not _last_alpha_active:
			_punch(_alpha_label)
	else:
		_alpha_label.visible = meter > 0.0
		_alpha_label.text = "ALPHA CHARGING"
		_alpha_label.scale = Vector2(1.0, 1.0)
		_alpha_bar_fill.color = Color(0.55, 0.85, 1.0)
		_alpha_bar_fill.size.x = ALPHA_BAR_WIDTH * clampf(meter, 0.0, 1.0)
	_last_alpha_active = active

func update_level(level_name: String, resource_name: String, resource_value: float, resource_color: Color, goal_text: String) -> void:
	_level_name_label.visible = true
	_level_name_label.text = level_name.to_upper()
	_level_name_label.add_theme_color_override("font_color", resource_color)
	_level_resource_label.visible = true
	_level_resource_label.text = "%s: %d" % [resource_name, int(resource_value)]
	_level_goal_label.visible = true
	_level_goal_label.text = goal_text

## boss_hp/boss_max_hp <= 0 hides the bar - only shown while a BossEntity is
## actively in its vulnerable phase (see boss_entity.gd).
func update_boss(visible_now: bool, boss_hp: float, boss_max_hp: float) -> void:
	_boss_label.visible = visible_now
	_boss_bar_bg.visible = visible_now
	_boss_bar_fill.visible = visible_now
	if not visible_now or boss_max_hp <= 0.0:
		return
	var ratio: float = clampf(boss_hp / boss_max_hp, 0.0, 1.0)
	_boss_label.text = "BOSS HP"
	_boss_bar_fill.size.x = 320.0 * ratio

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
