extends Node2D

## Animated pre-game title screen: bouncing brainrot generator icons
## (DVD-logo style, individually tap-interactive - see the floater tap
## mechanics below), a punchy pulsing "ALPHALIFE" wordmark, a scrolling
## marquee teasing the 12 upcoming levels (levels_preview.gd), and three
## explicit top-level entry points - ENDLESS MODE / LEVEL MODE / OPTIONS
## (.todo.md Title Screen Overhaul: "make Endless vs. Level Mode an explicit
## choice", replacing the old implicit tap-anywhere-to-start-endless prompt).
## Built procedurally like everything else here - see main.gd's header.

const FLOATER_PATHS := [
	"res://assets/sprites/gen_npc_farmer.png",
	"res://assets/sprites/gen_gyat_golem.png",
	"res://assets/sprites/gen_sigma_goblin.png",
	"res://assets/sprites/gen_ohio_rizzler.png",
	"res://assets/sprites/gen_skibidi_uncle.png",
	"res://assets/sprites/gen_fanum_tax.png",
	"res://assets/sprites/gen_mewing_monk.png",
]
const FLOATER_SCALE := 0.7
const FLOATER_SPEED_MIN := 60.0
const FLOATER_SPEED_MAX := 140.0
const MARQUEE_SPEED := 90.0

# Tappable floating junk (.todo.md Title Screen Overhaul) - each tap grows
# the floater a little and cycles it through a bright color, on top of the
# doc's original "vanish for a few seconds" idea: enough taps and it pops in
# a burst, vanishes, then drifts back in from a random edge as a fresh
# (un-grown, un-tinted) floater - a zero-stakes idle toy, same "always
# something clickable" philosophy as the in-run chaos pass.
const FLOATER_TAP_COLORS := [
	Color(1.0, 0.85, 0.1), Color(1.0, 0.2, 0.75), Color(0.3, 0.9, 1.0),
	Color(0.55, 1.0, 0.4), Color(1.0, 0.55, 0.15), Color(0.72, 0.31, 1.0),
]
const FLOATER_MAX_TAPS := 6
const FLOATER_GROW_STEP := 0.12
const FLOATER_MAX_SCALE_MULT := 1.0 + FLOATER_GROW_STEP * FLOATER_MAX_TAPS
const MENU_COMBO_TIMEOUT := 1.4

var _t: float = 0.0
var _started: bool = false
var _entrance_done: bool = false
var _vp_size: Vector2 = Vector2.ZERO

var _floaters: Array = [] # each: {"node": Sprite2D, "vel": Vector2, "tex_size": Vector2, "taps": int, "popped": bool}
var _title_label: Label
var _marquee_label: Label
var _marquee_width: float = 0.0
var _combo_label: Label
var _menu_combo: int = 0
var _menu_combo_t: float = 0.0

func _ready() -> void:
	randomize()
	# Reaching the title screen - app start, the MENU button, or LevelSelect's
	# own "< TITLE" - is the one deliberate wipe boundary for the current
	# campaign session's currency/upgrades (see GameState.session_snapshot).
	GameState.clear_session()
	GameState.clear_ghost()
	_vp_size = get_viewport().get_visible_rect().size
	_build_background()
	_build_floaters()
	_build_title()
	_build_combo_label()
	_build_marquee()
	_build_mode_buttons()
	_build_trophy()
	Music.play_title()

func _build_background() -> void:
	var bg := ColorRect.new()
	bg.size = _vp_size
	bg.color = Color(0.1, 0.08, 0.16)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.z_index = -20
	add_child(bg)

func _build_floaters() -> void:
	# Familiar generator faces drifting/bouncing off the screen edges like a
	# screensaver - cheap, endless motion that reads as "alive" the instant
	# the screen appears, and doubles as a teaser for the shop roster.
	for path in FLOATER_PATHS:
		var tex: Texture2D = load(path)
		var sprite := Sprite2D.new()
		sprite.texture = tex
		sprite.scale = Vector2(FLOATER_SCALE, FLOATER_SCALE)
		sprite.modulate = Color(1, 1, 1, 0.55)
		sprite.z_index = -10
		sprite.position = Vector2(randf_range(0, _vp_size.x), randf_range(0, _vp_size.y))
		add_child(sprite)

		var angle: float = randf_range(0, TAU)
		var speed: float = randf_range(FLOATER_SPEED_MIN, FLOATER_SPEED_MAX)
		_floaters.append({
			"node": sprite,
			"vel": Vector2(cos(angle), sin(angle)) * speed,
			"tex_size": tex.get_size(),
			"taps": 0,
			"popped": false,
			"tween": null,
		})

func _build_title() -> void:
	_title_label = Label.new()
	_title_label.text = "ALPHALIFE"
	_title_label.add_theme_font_size_override("font_size", 96)
	_title_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.1))
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_label.position = Vector2(0, _vp_size.y * 0.22)
	_title_label.size = Vector2(_vp_size.x, 120)
	_title_label.pivot_offset = Vector2(_vp_size.x / 2.0, 60)
	_title_label.scale = Vector2(0.2, 0.2)
	_title_label.modulate.a = 0.0
	add_child(_title_label)

	var tween := create_tween()
	tween.tween_property(_title_label, "scale", Vector2(1.0, 1.0), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_title_label, "modulate:a", 1.0, 0.25)
	tween.tween_callback(func(): _entrance_done = true)

	var subtitle := Label.new()
	subtitle.text = "no cap, no pause, no chill"
	subtitle.add_theme_font_size_override("font_size", 22)
	subtitle.add_theme_color_override("font_color", Color(0.85, 0.85, 0.95))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	subtitle.position = Vector2(0, _vp_size.y * 0.22 + 110)
	subtitle.size = Vector2(_vp_size.x, 30)
	add_child(subtitle)

## "MENU HYPE xN" - a menu-side echo of the in-run combo counter, built from
## chaining floater taps within MENU_COMBO_TIMEOUT of each other. Purely a
## zero-stakes idle-toy flourish, same spirit as the floater taps themselves.
func _build_combo_label() -> void:
	_combo_label = Label.new()
	_combo_label.add_theme_font_size_override("font_size", 24)
	_combo_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.1))
	_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_combo_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combo_label.position = Vector2(0, _vp_size.y * 0.58)
	_combo_label.size = Vector2(_vp_size.x, 32)
	_combo_label.visible = false
	add_child(_combo_label)

func _build_marquee() -> void:
	# Scrolling ticker advertising the 12-level Level Mode (see .todo.md,
	# "Level Mode") - names driven off levels_preview.gd so this and the
	# design doc can't silently drift apart... too much.
	_marquee_label = Label.new()
	_marquee_label.text = LevelsPreview.marquee_text()
	_marquee_label.add_theme_font_size_override("font_size", 20)
	_marquee_label.add_theme_color_override("font_color", Color(0.5, 0.9, 1.0))
	_marquee_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marquee_label.clip_text = false
	_marquee_label.position = Vector2(_vp_size.x, _vp_size.y - 56)
	add_child(_marquee_label)
	_marquee_width = maxf(_marquee_label.get_minimum_size().x, _vp_size.x)

## Three equally prominent entry points (.todo.md Title Screen Overhaul) -
## ENDLESS, CAMPAIGN, and OPTIONS, replacing the old implicit
## "tap/click/press any key anywhere" prompt that silently meant "start
## endless." A real Button (mouse_filter STOP) per choice so a press here is
## consumed by the button's own gui_input and never reaches
## _unhandled_input's floater-tap detection below.
func _build_mode_buttons() -> void:
	var btn_w := 200.0
	var btn_h := 56.0
	var gap := 20.0
	var total_w: float = btn_w * 3.0 + gap * 2.0
	var origin_x: float = _vp_size.x / 2.0 - total_w / 2.0
	var y: float = _vp_size.y * 0.68

	_build_mode_button("ENDLESS", Vector2(origin_x, y), Vector2(btn_w, btn_h), Color(0.55, 1.0, 0.4), Color(0.08, 0.25, 0.05), _start_endless)
	_build_mode_button("CAMPAIGN", Vector2(origin_x + btn_w + gap, y), Vector2(btn_w, btn_h), Color(0.5, 0.9, 1.0), Color(0.05, 0.15, 0.25), _go_to_levels)
	_build_mode_button("OPTIONS", Vector2(origin_x + (btn_w + gap) * 2.0, y), Vector2(btn_w, btn_h), Color(0.85, 0.85, 0.9), Color(0.15, 0.15, 0.2), _go_to_options)

func _build_mode_button(text: String, pos: Vector2, size: Vector2, bg: Color, font_color: Color, on_pressed: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.position = pos
	button.size = size
	button.add_theme_font_size_override("font_size", 20)
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.set_corner_radius_all(10)
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", style)
	button.add_theme_stylebox_override("pressed", style)
	button.add_theme_color_override("font_color", font_color)
	button.pressed.connect(on_pressed)
	add_child(button)

func _build_trophy() -> void:
	# Permanent bragging-rights badge (.todo.md Level 12) once The Algorithm
	# is defeated - read straight from save data, no Main instance needed.
	var cleared: Dictionary = SaveSystem.load_data().get("cleared_levels", {})
	if not cleared.get("algorithm_boss", false):
		return

	var trophy := Label.new()
	trophy.text = "★ THE ALGORITHM DEFEATED ★"
	trophy.add_theme_font_size_override("font_size", 18)
	trophy.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	trophy.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	trophy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trophy.position = Vector2(0, _vp_size.y * 0.22 + 138)
	trophy.size = Vector2(_vp_size.x, 26)
	add_child(trophy)

	var tween := create_tween()
	tween.set_loops()
	tween.tween_property(trophy, "modulate:a", 0.55, 1.1).set_trans(Tween.TRANS_SINE)
	tween.tween_property(trophy, "modulate:a", 1.0, 1.1).set_trans(Tween.TRANS_SINE)

func _go_to_levels() -> void:
	SFX.play_buy()
	Music.stop_title()
	get_tree().change_scene_to_file("res://scenes/LevelSelect.tscn")

func _go_to_options() -> void:
	SFX.play_buy()
	Music.stop_title()
	get_tree().change_scene_to_file("res://scenes/OptionsScreen.tscn")

func _process(delta: float) -> void:
	if _started:
		return
	_t += delta

	for f in _floaters:
		if f["popped"]:
			continue
		var sprite: Sprite2D = f["node"]
		var vel: Vector2 = f["vel"]
		var half: Vector2 = (f["tex_size"] as Vector2) * sprite.scale.x / 2.0
		sprite.position += vel * delta
		if sprite.position.x < half.x or sprite.position.x > _vp_size.x - half.x:
			vel.x = -vel.x
			sprite.position.x = clampf(sprite.position.x, half.x, _vp_size.x - half.x)
		if sprite.position.y < half.y or sprite.position.y > _vp_size.y - half.y:
			vel.y = -vel.y
			sprite.position.y = clampf(sprite.position.y, half.y, _vp_size.y - half.y)
		f["vel"] = vel
		sprite.rotation += delta * 0.4

	if _entrance_done:
		_title_label.rotation_degrees = sin(_t * 2.0) * 2.0
		var pulse: float = 1.0 + sin(_t * 3.0) * 0.03
		_title_label.scale = Vector2(pulse, pulse)

	_marquee_label.position.x -= MARQUEE_SPEED * delta
	if _marquee_label.position.x < -_marquee_width:
		_marquee_label.position.x = _vp_size.x

	if _menu_combo > 0:
		_menu_combo_t -= delta
		if _menu_combo_t <= 0.0:
			_menu_combo = 0
			_combo_label.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if _started:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_try_tap_floater(event.position)
	elif event is InputEventScreenTouch and event.pressed:
		_try_tap_floater(event.position)

func _try_tap_floater(pos: Vector2) -> void:
	for f in _floaters:
		if f["popped"]:
			continue
		var sprite: Sprite2D = f["node"]
		if not is_instance_valid(sprite) or not sprite.visible:
			continue
		var half: Vector2 = (f["tex_size"] as Vector2) * sprite.scale.x / 2.0
		var radius: float = maxf(half.x, half.y) * 1.15
		if sprite.position.distance_to(pos) <= radius:
			_on_floater_tapped(f)
			return

## Grows the floater, cycles it through FLOATER_TAP_COLORS, pops a small
## particle burst, plays a pitch-rising "boop", and feeds the menu-wide
## combo counter - at FLOATER_MAX_TAPS it pops instead (_pop_floater).
func _on_floater_tapped(f: Dictionary) -> void:
	f["taps"] = int(f["taps"]) + 1
	var taps: int = f["taps"]
	var sprite: Sprite2D = f["node"]
	var color: Color = FLOATER_TAP_COLORS[(taps - 1) % FLOATER_TAP_COLORS.size()]
	sprite.modulate = Color(color.r, color.g, color.b, 1.0)

	# Rapid mashing is the whole point of this mechanic, so kill any
	# still-running punch tween from the previous tap first - otherwise two
	# competing tweens fight over `scale` and the sprite visibly stutters.
	if f["tween"] != null and (f["tween"] as Tween).is_valid():
		(f["tween"] as Tween).kill()
	var scale_mult: float = clampf(1.0 + taps * FLOATER_GROW_STEP, 1.0, FLOATER_MAX_SCALE_MULT)
	var target_scale: Vector2 = Vector2.ONE * FLOATER_SCALE * scale_mult
	var tween := sprite.create_tween()
	f["tween"] = tween
	tween.tween_property(sprite, "scale", target_scale * 1.15, 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(sprite, "scale", target_scale, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	_spawn_menu_burst(sprite.position, color, 8 + taps)
	SFX.play_menu_boop(taps)
	_register_menu_combo(sprite.position)

	if taps >= FLOATER_MAX_TAPS:
		_pop_floater(f)

## Bigger burst + airhorn + a random Phrases.gd combo phrase, then fades out
## and hides for a few seconds before _respawn_floater() brings it back in
## fresh from a random screen edge - the doc's original "vanish for a few
## seconds" idea, now the payoff at the end of the grow/color-cycle loop
## above instead of the only thing tapping does.
func _pop_floater(f: Dictionary) -> void:
	f["popped"] = true
	var sprite: Sprite2D = f["node"]
	if f["tween"] != null and (f["tween"] as Tween).is_valid():
		(f["tween"] as Tween).kill()
	_spawn_menu_burst(sprite.position, Color(1, 1, 1), 26)
	SFX.play_airhorn()
	_spawn_menu_text(Phrases.random_combo(), sprite.position, Color(1.0, 0.85, 0.2))

	var tween := sprite.create_tween()
	f["tween"] = tween
	tween.tween_property(sprite, "scale", sprite.scale * 1.3, 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(sprite, "modulate:a", 0.0, 0.25)
	tween.tween_callback(func(): sprite.visible = false)

	var t := get_tree().create_timer(randf_range(1.5, 3.0))
	t.timeout.connect(_respawn_floater.bind(f))

func _respawn_floater(f: Dictionary) -> void:
	if _started:
		return
	var sprite: Sprite2D = f["node"]
	if not is_instance_valid(sprite):
		return
	f["taps"] = 0
	f["popped"] = false
	f["tween"] = null

	var half: Vector2 = (f["tex_size"] as Vector2) * FLOATER_SCALE / 2.0
	var edge: int = randi() % 4
	var pos: Vector2
	match edge:
		0: pos = Vector2(randf_range(0, _vp_size.x), -half.y)
		1: pos = Vector2(randf_range(0, _vp_size.x), _vp_size.y + half.y)
		2: pos = Vector2(-half.x, randf_range(0, _vp_size.y))
		_: pos = Vector2(_vp_size.x + half.x, randf_range(0, _vp_size.y))
	sprite.position = pos
	sprite.scale = Vector2.ONE * FLOATER_SCALE
	sprite.rotation = 0.0
	sprite.modulate = Color(1, 1, 1, 0.0)
	sprite.visible = true

	var angle: float = randf_range(0, TAU)
	var speed: float = randf_range(FLOATER_SPEED_MIN, FLOATER_SPEED_MAX)
	f["vel"] = Vector2(cos(angle), sin(angle)) * speed

	var tween := sprite.create_tween()
	tween.tween_property(sprite, "modulate:a", 0.55, 0.3)

## "MENU HYPE xN" - chaining floater taps within MENU_COMBO_TIMEOUT builds a
## menu-side combo, mirroring main.gd's in-run combo counter; every 5 also
## fires a bonus phrase, same milestone-escalation shape as gameplay.
func _register_menu_combo(pos: Vector2) -> void:
	_menu_combo += 1
	_menu_combo_t = MENU_COMBO_TIMEOUT
	_combo_label.visible = true
	_combo_label.text = "MENU HYPE x%d" % _menu_combo
	_punch(_combo_label)
	if _menu_combo % 5 == 0:
		SFX.play_combo_milestone()
		_spawn_menu_text(Phrases.random_combo(), pos + Vector2(0, -50), Color(1.0, 0.85, 0.1))

func _punch(label: Label) -> void:
	label.pivot_offset = label.size / 2.0
	label.scale = Vector2(1.4, 1.4)
	var tween := create_tween()
	tween.tween_property(label, "scale", Vector2(1.0, 1.0), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _spawn_menu_burst(pos: Vector2, color: Color, amount: int) -> void:
	var particles := CPUParticles2D.new()
	add_child(particles)
	particles.position = pos
	particles.emitting = true
	particles.one_shot = true
	particles.amount = amount
	particles.lifetime = 0.5
	particles.explosiveness = 1.0
	particles.direction = Vector2.UP
	particles.spread = 180.0
	particles.gravity = Vector2(0, 500)
	particles.initial_velocity_min = 80.0
	particles.initial_velocity_max = 220.0
	particles.scale_amount_min = 3.0
	particles.scale_amount_max = 6.0
	particles.color = color
	get_tree().create_timer(0.6).timeout.connect(particles.queue_free)

func _spawn_menu_text(text: String, pos: Vector2, color: Color) -> void:
	var ft := FloatingText.new()
	add_child(ft)
	ft.setup(text, pos, color)

func _start_endless() -> void:
	if _started:
		return
	_started = true
	SFX.play_achievement()
	Music.stop_title()
	var tween := create_tween()
	tween.tween_property(_title_label, "modulate:a", 0.0, 0.2)
	tween.tween_callback(func():
		GameState.pending_level_id = ""
		get_tree().change_scene_to_file("res://scenes/Main.tscn")
	)
