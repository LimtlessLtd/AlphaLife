extends Node2D

## Grid of 12 tappable level tiles (locked/unlocked/cleared), reached from
## the title screen. Built procedurally like everything else in this project
## - see main.gd's header. Tapping an unlocked tile stashes the level id in
## GameState.pending_level_id and hands off to Main.tscn, which reads it
## back out in main.gd's _ready().

const COLS := 3
const TILE_W := 220.0
const TILE_H := 118.0
const GAP_X := 20.0
const GAP_Y := 18.0

var _cleared: Dictionary = {}

func _ready() -> void:
	_cleared = SaveSystem.load_data().get("cleared_levels", {})
	var vp_size: Vector2 = get_viewport().get_visible_rect().size

	var bg := ColorRect.new()
	bg.size = vp_size
	bg.color = Color(0.1, 0.08, 0.16)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	_build_header(vp_size)
	_build_grid(vp_size)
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
	var rows: int = int(ceil(float(LevelDefs.LIST.size()) / float(COLS)))
	var grid_w: float = COLS * TILE_W + (COLS - 1) * GAP_X
	var origin_x: float = (vp_size.x - grid_w) / 2.0
	var origin_y: float = 100.0

	for i in range(LevelDefs.LIST.size()):
		var def: Dictionary = LevelDefs.LIST[i]
		var col: int = i % COLS
		var row: int = i / COLS
		var pos := Vector2(origin_x + col * (TILE_W + GAP_X), origin_y + row * (TILE_H + GAP_Y))
		_build_tile(def, pos)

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

func _build_endless_button(vp_size: Vector2) -> void:
	var rows: int = int(ceil(float(LevelDefs.LIST.size()) / float(COLS)))
	var grid_w: float = COLS * TILE_W + (COLS - 1) * GAP_X
	var origin_x: float = (vp_size.x - grid_w) / 2.0
	var y: float = 100.0 + rows * (TILE_H + GAP_Y) + 10.0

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
	get_tree().change_scene_to_file("res://scenes/Main.tscn")

func _go_back() -> void:
	SFX.play_ui_toggle()
	Music.stop_title()
	get_tree().change_scene_to_file("res://scenes/TitleScreen.tscn")
