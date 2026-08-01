class_name Hud
extends CanvasLayer

## Always-visible run stats. Pure display - main.gd pushes state in every
## frame via update_state(), this never reads game state itself.
var _aura_label: Label
var _aura_icon: TextureRect
var _currency_name: String = "AURA"
var _combo_label: Label
var _stats_label: Label
var _no_gains_label: Label
var _alpha_label: Label
var _alpha_bar_bg: ColorRect
var _alpha_bar_fill: ColorRect
var _level_name_label: Label
var _level_goal_label: Label
var _boss_bar_bg: ColorRect
var _boss_bar_fill: ColorRect
var _boss_label: Label
var _level_progress_bar_bg: ColorRect
var _level_progress_bar_fill: ColorRect
var _level_progress_width: float = 0.0
var _last_combo: int = -1
var _last_paused: bool = false
var _last_alpha_active: bool = false
var _root: Control
var _last_hyperfocus: bool = false
var _brainrot_label: Label
var _brainrot_bar_bg: ColorRect
var _brainrot_bar_fill: ColorRect
var _attribution_label: Label

const ALPHA_BAR_WIDTH := 240.0
const BRAINROT_BAR_WIDTH := 160.0

func _ready() -> void:
	layer = 10

	var vp_size: Vector2 = get_viewport().get_visible_rect().size

	var control := Control.new()
	control.set_anchors_preset(Control.PRESET_FULL_RECT)
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(control)
	_root = control

	# Level Mode gives each level its own currency name/icon for flavor
	# (set_currency()) - still the exact same shared `aura` value underneath,
	# see main.gd._award_aura(). Defaults to the generic Aura coin/name so
	# endless mode needs no extra wiring.
	_aura_icon = TextureRect.new()
	_aura_icon.texture = load("res://assets/sprites/pickup_aura.png")
	_aura_icon.position = Vector2(20, 14)
	_aura_icon.size = Vector2(28, 28)
	_aura_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_aura_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	control.add_child(_aura_icon)

	# Font size trimmed from the endless-only 28->24 and the layout below
	# nudged down a row - Level Mode's currency names ("Algorithm Fragments",
	# not just "Aura") run a lot wider than the generic label ever did.
	_aura_label = Label.new()
	_aura_label.position = Vector2(54, 18)
	_aura_label.add_theme_font_size_override("font_size", 24)
	_aura_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.2))
	control.add_child(_aura_label)

	_no_gains_label = Label.new()
	_no_gains_label.position = Vector2(20, 46)
	_no_gains_label.add_theme_font_size_override("font_size", 13)
	_no_gains_label.add_theme_color_override("font_color", Color(1.0, 0.4, 0.4))
	_no_gains_label.visible = false
	control.add_child(_no_gains_label)

	_combo_label = Label.new()
	_combo_label.position = Vector2(20, 64)
	_combo_label.add_theme_font_size_override("font_size", 20)
	_combo_label.add_theme_color_override("font_color", Color(1, 1, 1))
	control.add_child(_combo_label)

	_stats_label = Label.new()
	_stats_label.position = Vector2(20, 92)
	_stats_label.add_theme_font_size_override("font_size", 14)
	_stats_label.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85))
	control.add_child(_stats_label)

	# Brainrot meter (.todo.md Fresh Ideas) - squeezed into the one open gap
	# left in the top-left column, between _stats_label (y92) and
	# shop_overlay.gd's SHOP toggle button (y130) - only visible while at
	# least one chaos system is active, so it never eats that gap otherwise.
	_brainrot_label = Label.new()
	_brainrot_label.position = Vector2(20, 106)
	_brainrot_label.add_theme_font_size_override("font_size", 11)
	_brainrot_label.add_theme_color_override("font_color", Color(0.85, 0.5, 1.0))
	_brainrot_label.visible = false
	control.add_child(_brainrot_label)

	_brainrot_bar_bg = ColorRect.new()
	_brainrot_bar_bg.color = Color(1, 1, 1, 0.15)
	_brainrot_bar_bg.position = Vector2(20, 121)
	_brainrot_bar_bg.size = Vector2(BRAINROT_BAR_WIDTH, 5)
	_brainrot_bar_bg.visible = false
	control.add_child(_brainrot_bar_bg)

	_brainrot_bar_fill = ColorRect.new()
	_brainrot_bar_fill.color = Color(0.85, 0.3, 1.0)
	_brainrot_bar_fill.position = Vector2(20, 121)
	_brainrot_bar_fill.size = Vector2(0, 5)
	_brainrot_bar_fill.visible = false
	control.add_child(_brainrot_bar_fill)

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

	_level_goal_label = Label.new()
	_level_goal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_level_goal_label.add_theme_font_size_override("font_size", 14)
	_level_goal_label.add_theme_color_override("font_color", Color(0.8, 0.85, 0.9))
	_level_goal_label.position = Vector2(level_center - 220, 38)
	_level_goal_label.size = Vector2(440, 20)
	_level_goal_label.visible = false
	control.add_child(_level_goal_label)

	_boss_label = Label.new()
	_boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_label.add_theme_font_size_override("font_size", 14)
	_boss_label.add_theme_color_override("font_color", Color(1.0, 0.4, 0.4))
	_boss_label.position = Vector2(level_center - 160, 62)
	_boss_label.size = Vector2(320, 18)
	_boss_label.visible = false
	control.add_child(_boss_label)

	_boss_bar_bg = ColorRect.new()
	_boss_bar_bg.color = Color(1, 1, 1, 0.15)
	_boss_bar_bg.position = Vector2(level_center - 160, 80)
	_boss_bar_bg.size = Vector2(320, 12)
	_boss_bar_bg.visible = false
	control.add_child(_boss_bar_bg)

	_boss_bar_fill = ColorRect.new()
	_boss_bar_fill.color = Color(1.0, 0.3, 0.3)
	_boss_bar_fill.position = Vector2(level_center - 160, 80)
	_boss_bar_fill.size = Vector2(320, 12)
	_boss_bar_fill.visible = false
	control.add_child(_boss_bar_fill)

	# Bottom-of-screen level goal progress - sits just under the MENU button
	# (main.gd._build_menu_button(), bottom-right, bottom edge at
	# vp_size.y - 20) so it doesn't collide with it. Level Mode only
	# (update_level() is never called in endless mode).
	_level_progress_width = vp_size.x - 40.0
	_level_progress_bar_bg = ColorRect.new()
	_level_progress_bar_bg.color = Color(1, 1, 1, 0.15)
	_level_progress_bar_bg.position = Vector2(20, vp_size.y - 14.0)
	_level_progress_bar_bg.size = Vector2(_level_progress_width, 8)
	_level_progress_bar_bg.visible = false
	control.add_child(_level_progress_bar_bg)

	_level_progress_bar_fill = ColorRect.new()
	_level_progress_bar_fill.color = Color(0.5, 0.9, 1.0)
	_level_progress_bar_fill.position = Vector2(20, vp_size.y - 14.0)
	_level_progress_bar_fill.size = Vector2(0, 8)
	_level_progress_bar_fill.visible = false
	control.add_child(_level_progress_bar_fill)

	# Music attribution (.todo.md "Use Real Audio Clips And Meme Songs") -
	# small bottom-right text, sat just above main.gd's MENU button (y
	# vp_size.y-64) and clear of the full-width level progress bar below it
	# (y vp_size.y-14). Hidden until set_music_attribution() has real text -
	# not every scene using Hud necessarily calls it.
	_attribution_label = Label.new()
	_attribution_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_attribution_label.add_theme_font_size_override("font_size", 10)
	_attribution_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.45))
	_attribution_label.position = Vector2(vp_size.x - 270.0, vp_size.y - 84.0)
	_attribution_label.size = Vector2(260, 16)
	_attribution_label.visible = false
	control.add_child(_attribution_label)

## Level Mode relabels the currency readout to that level's own name/icon
## (set_currency()) - the number itself is always the same shared `aura`.
func set_currency(currency_name: String, icon_path: String) -> void:
	_currency_name = currency_name
	_aura_icon.texture = load(icon_path)

## Music attribution (.todo.md "Use Real Audio Clips And Meme Songs") -
## see MemeAudio's header for the scope limit (attribution text only, no
## actual licensed audio playback wired up).
func set_music_attribution(song: String) -> void:
	_attribution_label.text = "♪ " + song
	_attribution_label.visible = true

func update_state(aura: float, combo: int, best_combo: int, distance: int, fails: int, idle_rate: float, gains_paused: bool = false) -> void:
	_aura_label.text = "%s: %s" % [_currency_name, NumberFormat.compact(aura)]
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

## Hyperfocus (.todo.md Mode Stacking) - "HUD desaturates except the
## runner": dims the whole HUD root toward gray rather than the runner
## itself (Hud never renders the runner - main.gd's flash_layer/world do,
## neither of which this touches), sold entirely through the vignette tint
## + this dim, no separate desaturation shader needed.
func set_hyperfocus(active: bool) -> void:
	if active == _last_hyperfocus:
		return
	_last_hyperfocus = active
	_root.modulate = Color(0.5, 0.5, 0.5, 1.0) if active else Color(1, 1, 1, 1)

## Brainrot meter (.todo.md Fresh Ideas) - gamifies the Endgame chaos
## ceiling design goal: fills with how many chaos systems main.gd's
## _active_chaos_system_count() currently counts as active, out of
## max_count (main.gd passes the same threshold chaos_overload's
## achievement fires at, so the bar visibly maxes out exactly when that
## achievement pops). Hidden entirely at 0 so it never eats HUD space when
## nothing's stacked.
func update_brainrot(count: int, max_count: int) -> void:
	var visible_now: bool = count > 0
	_brainrot_label.visible = visible_now
	_brainrot_bar_bg.visible = visible_now
	_brainrot_bar_fill.visible = visible_now
	if not visible_now:
		return
	_brainrot_label.text = "BRAINROT %d/%d" % [count, max_count]
	_brainrot_bar_fill.color = Color(1.0, 0.3, 0.85) if count >= max_count else Color(0.85, 0.3, 1.0)
	_brainrot_bar_fill.size.x = BRAINROT_BAR_WIDTH * clampf(float(count) / float(max_count), 0.0, 1.0)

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

## resource_color: purely cosmetic (level_defs.gd's per-level theme color for
## this level's name text) - Aura is the one currency every mode shares now
## (see main.gd._award_aura()), so there's no separate resource number to
## show here anymore. goal_ratio (0-1): raw progress toward level completion,
## main.gd._level_progress_ratio() - drives the bottom-of-screen bar so goal
## progress reads at a glance instead of only via the goal_text line.
func update_level(level_name: String, resource_color: Color, goal_text: String, goal_ratio: float) -> void:
	_level_name_label.visible = true
	_level_name_label.text = level_name.to_upper()
	_level_name_label.add_theme_color_override("font_color", resource_color)
	_level_goal_label.visible = true
	_level_goal_label.text = goal_text
	_level_progress_bar_bg.visible = true
	_level_progress_bar_fill.visible = true
	_level_progress_bar_fill.color = resource_color
	_level_progress_bar_fill.size.x = _level_progress_width * clampf(goal_ratio, 0.0, 1.0)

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
