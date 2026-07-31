extends Node2D

## Animated pre-game title screen: bouncing brainrot generator icons
## (DVD-logo style), a punchy pulsing "ALPHALIFE" wordmark, and a scrolling
## marquee teasing the 12 upcoming levels (levels_preview.gd). Tap/click/
## press-any-key anywhere jumps straight into main.gd's endless run - no
## menu tree, no settings, matching this project's "zero downtime" ethos.
## Built procedurally like everything else here - see main.gd's header.

const FLOATER_PATHS := [
	"res://assets/sprites/gen_npc_farmer.svg",
	"res://assets/sprites/gen_gyat_golem.svg",
	"res://assets/sprites/gen_sigma_goblin.svg",
	"res://assets/sprites/gen_ohio_rizzler.svg",
	"res://assets/sprites/gen_skibidi_uncle.svg",
	"res://assets/sprites/gen_fanum_tax.svg",
	"res://assets/sprites/gen_mewing_monk.svg",
]
const FLOATER_SCALE := 0.7
const FLOATER_SPEED_MIN := 60.0
const FLOATER_SPEED_MAX := 140.0
const MARQUEE_SPEED := 90.0
const PROMPT_BLINK_SPEED := 3.2

var _t: float = 0.0
var _started: bool = false
var _entrance_done: bool = false
var _vp_size: Vector2 = Vector2.ZERO

var _floaters: Array = [] # each: {"node": Sprite2D, "vel": Vector2, "half": Vector2}
var _title_label: Label
var _prompt_label: Label
var _marquee_label: Label
var _marquee_width: float = 0.0

func _ready() -> void:
	randomize()
	_vp_size = get_viewport().get_visible_rect().size
	_build_background()
	_build_floaters()
	_build_title()
	_build_marquee()
	_build_levels_button()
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
		var half: Vector2 = tex.get_size() * FLOATER_SCALE / 2.0
		_floaters.append({
			"node": sprite,
			"vel": Vector2(cos(angle), sin(angle)) * speed,
			"half": half,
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

	_prompt_label = Label.new()
	_prompt_label.text = "TAP / CLICK / PRESS ANY KEY TO START"
	_prompt_label.add_theme_font_size_override("font_size", 26)
	_prompt_label.add_theme_color_override("font_color", Color(1, 1, 1))
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_label.position = Vector2(0, _vp_size.y * 0.65)
	_prompt_label.size = Vector2(_vp_size.x, 34)
	add_child(_prompt_label)

func _build_marquee() -> void:
	# Scrolling ticker previewing the 12-level "next project" (see .todo.md,
	# NEXT PROJECT: Level Mode) - names driven off levels_preview.gd so this
	# and the design doc can't silently drift apart... too much.
	_marquee_label = Label.new()
	_marquee_label.text = LevelsPreview.marquee_text()
	_marquee_label.add_theme_font_size_override("font_size", 20)
	_marquee_label.add_theme_color_override("font_color", Color(0.5, 0.9, 1.0))
	_marquee_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marquee_label.clip_text = false
	_marquee_label.position = Vector2(_vp_size.x, _vp_size.y - 56)
	add_child(_marquee_label)
	_marquee_width = maxf(_marquee_label.get_minimum_size().x, _vp_size.x)

func _build_levels_button() -> void:
	# A real Button (mouse_filter STOP) so a tap here is consumed by the
	# button's own gui_input and never reaches _unhandled_input below -
	# same reason shop_overlay.gd's toggle doesn't also trigger a tap bonus.
	var button := Button.new()
	button.text = "LEVELS"
	button.size = Vector2(170, 52)
	button.position = Vector2(_vp_size.x / 2.0 - 85, _vp_size.y * 0.78)
	button.add_theme_font_size_override("font_size", 22)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.5, 0.9, 1.0)
	style.set_corner_radius_all(10)
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", style)
	button.add_theme_stylebox_override("pressed", style)
	button.add_theme_color_override("font_color", Color(0.05, 0.15, 0.25))
	button.pressed.connect(_go_to_levels)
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

func _process(delta: float) -> void:
	if _started:
		return
	_t += delta

	for f in _floaters:
		var sprite: Sprite2D = f["node"]
		var vel: Vector2 = f["vel"]
		var half: Vector2 = f["half"]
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

	_prompt_label.modulate.a = 0.5 + sin(_t * PROMPT_BLINK_SPEED) * 0.5

	_marquee_label.position.x -= MARQUEE_SPEED * delta
	if _marquee_label.position.x < -_marquee_width:
		_marquee_label.position.x = _vp_size.x

func _unhandled_input(event: InputEvent) -> void:
	if _started:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		_start_game()
	elif event is InputEventMouseButton and event.pressed:
		_start_game()
	elif event is InputEventScreenTouch and event.pressed:
		_start_game()

func _start_game() -> void:
	_started = true
	SFX.play_achievement()
	Music.stop_title()
	var tween := create_tween()
	tween.tween_property(_title_label, "modulate:a", 0.0, 0.2)
	tween.parallel().tween_property(_prompt_label, "modulate:a", 0.0, 0.2)
	tween.tween_callback(func(): get_tree().change_scene_to_file("res://scenes/Main.tscn"))
