extends Node2D

## Grid of 12 tappable level tiles (locked/unlocked/cleared), reached from
## the title screen. Built procedurally like everything else in this project
## - see main.gd's header. Tapping an unlocked tile stashes the level id in
## GameState.pending_level_id and hands off to Main.tscn, which reads it
## back out in main.gd's _ready(). Secret Level 13 (.todo.md) is the one
## exception - it hands off to SpaceWorld.tscn instead (see _on_tile_pressed()).

const COLS := 3
const TILE_W := 220.0
const TILE_H := 118.0
const GAP_X := 20.0
const GAP_Y := 18.0

var _cleared: Dictionary = {}
var _normal_defs: Array = [] # LevelDefs.LIST minus the secret entry
var _secret_def: Dictionary = {}

func _ready() -> void:
	_cleared = SaveSystem.load_data().get("cleared_levels", {})
	for def in LevelDefs.LIST:
		if def.get("secret", false):
			_secret_def = def
		else:
			_normal_defs.append(def)
	var vp_size: Vector2 = get_viewport().get_visible_rect().size

	var bg := ColorRect.new()
	bg.size = vp_size
	bg.color = Color(0.1, 0.08, 0.16)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	_build_header(vp_size)
	_build_grid(vp_size)
	if not _secret_def.is_empty():
		_build_secret_tile(vp_size)
	_build_endless_button(vp_size)
	Music.play_title()

func _build_header(vp_size: Vector2) -> void:
	var title := Label.new()
	title.text = "SELECT LEVEL"
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.1))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.position = Vector2(0, 24)
	title.size = Vector2(vp_size.x, 56)
	add_child(title)

	var back := Button.new()
	back.text = "< TITLE"
	back.position = Vector2(20, 24)
	back.size = Vector2(110, 40)
	back.add_theme_font_size_override("font_size", 16)
	back.pressed.connect(_go_back)
	add_child(back)

func _build_grid(vp_size: Vector2) -> void:
	var grid_w: float = COLS * TILE_W + (COLS - 1) * GAP_X
	var origin_x: float = (vp_size.x - grid_w) / 2.0
	var origin_y: float = 100.0

	for i in range(_normal_defs.size()):
		var def: Dictionary = _normal_defs[i]
		var col: int = i % COLS
		var row: int = i / COLS
		var pos := Vector2(origin_x + col * (TILE_W + GAP_X), origin_y + row * (TILE_H + GAP_Y))
		_build_tile(def, pos)

func _grid_rows() -> int:
	return int(ceil(float(_normal_defs.size()) / float(COLS)))

func _build_tile(def: Dictionary, pos: Vector2) -> void:
	var unlocked: bool = GameState.is_unlocked(def.id, _cleared)
	var cleared: bool = _cleared.get(def.id, false)

	var button := Button.new()
	button.position = pos
	button.size = Vector2(TILE_W, TILE_H)
	button.disabled = not unlocked
	button.clip_text = true
	button.autowrap_mode = TextServer.AUTOWRAP_WORD

	var style := StyleBoxFlat.new()
	style.set_corner_radius_all(10)
	style.set_content_margin_all(10)
	if cleared:
		style.bg_color = Color(0.16, 0.14, 0.04, 0.95)
		style.border_color = def.resource_color
	elif unlocked:
		style.bg_color = Color(0.08, 0.08, 0.12, 0.95)
		style.border_color = Color(def.resource_color, 0.7)
	else:
		style.bg_color = Color(0.05, 0.05, 0.06, 0.9)
		style.border_color = Color(0.3, 0.3, 0.32)
	style.set_border_width_all(3)
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", style)
	button.add_theme_stylebox_override("disabled", style)

	var label_text: String = "%d. %s" % [int(def.index), def.name]
	if cleared:
		label_text += "\n★ CLEARED"
	elif not unlocked:
		label_text = "%d. LOCKED" % int(def.index)
	button.text = label_text
	button.add_theme_font_size_override("font_size", 15)
	var font_color: Color = Color(1, 1, 1) if unlocked else Color(0.5, 0.5, 0.52)
	button.add_theme_color_override("font_color", font_color)
	button.add_theme_color_override("font_color_disabled", Color(0.5, 0.5, 0.52))

	if unlocked:
		button.pressed.connect(_on_tile_pressed.bind(def.id))
	add_child(button)

## Secret Level 13 (.todo.md) - a single wide row below the normal grid.
## Shows a "???" silhouette (no name/flavor at all) until GameState.
## is_unlocked() clears, then reveals it with a one-shot glitch/flash pulse
## instead of the plain locked->unlocked tile-restyle every normal level
## gets - "reveals ... with its own distinct glitch/flash beat" per the
## design note.
func _build_secret_tile(vp_size: Vector2) -> void:
	var grid_w: float = COLS * TILE_W + (COLS - 1) * GAP_X
	var origin_x: float = (vp_size.x - grid_w) / 2.0
	var y: float = 100.0 + _grid_rows() * (TILE_H + GAP_Y) + 4.0
	var unlocked: bool = GameState.is_unlocked(_secret_def.id, _cleared)
	var cleared: bool = _cleared.get(_secret_def.id, false)

	var button := Button.new()
	button.position = Vector2(origin_x, y)
	button.size = Vector2(grid_w, 64)
	button.disabled = not unlocked
	button.clip_text = true

	var style := StyleBoxFlat.new()
	style.set_corner_radius_all(10)
	style.set_content_margin_all(10)
	style.set_border_width_all(3)
	if not unlocked:
		style.bg_color = Color(0.04, 0.04, 0.05, 0.9)
		style.border_color = Color(0.2, 0.2, 0.24)
		button.text = "??? - clear every level above to reveal"
		button.add_theme_color_override("font_color", Color(0.4, 0.4, 0.45))
	else:
		style.bg_color = Color(0.1, 0.06, 0.2, 0.95)
		style.border_color = _secret_def.resource_color
		button.text = ("13. %s\n★ CLEARED" % _secret_def.name) if cleared else ("13. %s - UNLOCKED" % _secret_def.name)
		button.add_theme_color_override("font_color", Color(1, 1, 1))
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", style)
	button.add_theme_stylebox_override("disabled", style)
	add_child(button)

	if unlocked:
		button.pressed.connect(_on_tile_pressed.bind(_secret_def.id))
		# One-shot reveal pulse - scale-punch + a quick hue-cycle flash on
		# the border color, distinct from every other tile's static style.
		button.pivot_offset = button.size / 2.0
		button.scale = Vector2(0.85, 0.85)
		button.modulate = Color(2.0, 2.0, 2.0)
		var tween := create_tween()
		tween.tween_property(button, "scale", Vector2(1.0, 1.0), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(button, "modulate", Color(1, 1, 1), 0.5)

func _build_endless_button(vp_size: Vector2) -> void:
	var grid_w: float = COLS * TILE_W + (COLS - 1) * GAP_X
	var origin_x: float = (vp_size.x - grid_w) / 2.0
	var y: float = 100.0 + _grid_rows() * (TILE_H + GAP_Y) + 10.0
	if not _secret_def.is_empty():
		y += 64.0 + 10.0

	var button := Button.new()
	button.text = "ENDLESS / FREE RUN"
	button.position = Vector2(origin_x, y)
	button.size = Vector2(grid_w, 56)
	button.add_theme_font_size_override("font_size", 20)

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.55, 1.0, 0.4)
	style.set_corner_radius_all(10)
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", style)
	button.add_theme_color_override("font_color", Color(0.08, 0.25, 0.05))
	button.pressed.connect(_on_tile_pressed.bind(""))
	add_child(button)

func _on_tile_pressed(id: String) -> void:
	GameState.pending_level_id = id
	SFX.play_buy()
	Music.stop_title()
	var is_secret: bool = not _secret_def.is_empty() and id == _secret_def.id
	var scene_path: String = "res://scenes/SpaceWorld.tscn" if is_secret else "res://scenes/Main.tscn"
	get_tree().change_scene_to_file(scene_path)

func _go_back() -> void:
	SFX.play_ui_toggle()
	Music.stop_title()
	get_tree().change_scene_to_file("res://scenes/TitleScreen.tscn")
