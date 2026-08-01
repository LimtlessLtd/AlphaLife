class_name LevelBackground
extends Node2D

## Procedural layered parallax backdrop for Level Mode (see .todo.md
## "NEXT PROJECT: Level Mode"). Sibling to lane_track.gd, built the same
## no-imported-art way: far/mid/near Node2D layers of simple Polygon2D/
## Sprite2D shapes that scroll downward (this is a vertical runner) at
## different fractions of run_speed, plus 1-2 low-opacity cameo sprites
## drawn from the game's existing generator cast. lane_track keeps its own
## z_index of -10 and sits on top of these (-30/-25/-20).
##
## Each theme is a color palette + a motif shape kind + optional cameo
## sprites - not bespoke hand-drawn art per theme, so this stays cheap to
## extend for all 12 levels while still giving each one a distinct palette,
## silhouette language, and cast cameo.
const THEMES := {
	"sewer": {"far": Color(0.07, 0.11, 0.09), "mid": Color(0.11, 0.17, 0.14), "near": Color(0.16, 0.24, 0.2), "shape": "pipes", "cameo": ["res://assets/sprites/gen_skibidi_uncle.png"]},
	"ohio": {"far": Color(0.25, 0.12, 0.3), "mid": Color(0.35, 0.18, 0.4), "near": Color(0.42, 0.26, 0.46), "shape": "houses", "cameo": ["res://assets/sprites/gen_ohio_rizzler.png"], "hue_cycle": true},
	"rizz_party": {"far": Color(0.25, 0.05, 0.3), "mid": Color(0.4, 0.1, 0.45), "near": Color(0.55, 0.15, 0.6), "shape": "houses", "cameo": ["res://assets/sprites/gen_ohio_rizzler.png"]},
	"colosseum": {"far": Color(0.25, 0.18, 0.12), "mid": Color(0.35, 0.25, 0.18), "near": Color(0.45, 0.32, 0.22), "shape": "tiers", "cameo": ["res://assets/sprites/gen_gyat_golem.png"]},
	"grindset_gym": {"far": Color(0.08, 0.08, 0.1), "mid": Color(0.14, 0.14, 0.17), "near": Color(0.2, 0.2, 0.24), "shape": "billboards", "cameo": ["res://assets/sprites/gen_sigma_goblin.png"]},
	"back_alley_market": {"far": Color(0.1, 0.08, 0.12), "mid": Color(0.16, 0.13, 0.18), "near": Color(0.22, 0.18, 0.24), "shape": "stalls", "cameo": ["res://assets/sprites/gen_fanum_tax.png"]},
	"zen_dojo": {"far": Color(0.5, 0.56, 0.6), "mid": Color(0.6, 0.65, 0.68), "near": Color(0.72, 0.77, 0.78), "shape": "peaks", "cameo": ["res://assets/sprites/gen_mewing_monk.png"]},
	"pixel_farm": {"far": Color(0.32, 0.28, 0.1), "mid": Color(0.42, 0.36, 0.15), "near": Color(0.52, 0.45, 0.2), "shape": "crops", "cameo": ["res://assets/sprites/gen_npc_farmer.png"]},
	"dance_floor": {"far": Color(0.1, 0.05, 0.15), "mid": Color(0.2, 0.08, 0.25), "near": Color(0.32, 0.13, 0.38), "shape": "beams", "cameo": ["res://assets/sprites/gen_ohio_rizzler.png"]},
	"corrupted_void": {"far": Color(0.05, 0.05, 0.08), "mid": Color(0.1, 0.05, 0.12), "near": Color(0.15, 0.08, 0.18), "shape": "scanlines", "cameo": ["res://assets/sprites/gen_skibidi_uncle.png"], "glitch": true},
	"hyperspeed": {"far": Color(0.05, 0.02, 0.12), "mid": Color(0.16, 0.05, 0.32), "near": Color(0.32, 0.1, 0.5), "shape": "streaks", "cameo": []},
	"glitch_code_void": {"far": Color(0.02, 0.06, 0.04), "mid": Color(0.04, 0.13, 0.08), "near": Color(0.06, 0.22, 0.12), "shape": "scanlines", "cameo": ["res://assets/sprites/gen_gyat_golem.png"], "glitch": true},
	# Secret Level 13 - Space World (.todo.md). "particles" for far/mid too
	# (not just the near layer every other theme already hardcodes it for)
	# turns the exact same existing layer system into a 3-depth starfield -
	# no new shape code needed, just three star-colored layers at increasing
	# brightness/density. Cameo drift cast is 2 of the "Space World enemy/
	# cameo material" cast (the rest are space_spawner.gd's actual junk).
	"space": {"far": Color(0.03, 0.03, 0.1), "mid": Color(0.06, 0.06, 0.18), "near": Color(0.12, 0.1, 0.28), "shape": "particles", "cameo": ["res://assets/sprites/space_ballerina_cappuccina.png", "res://assets/sprites/space_chimpanzini_bananini.png"]},
}
const BAND_SHAPES := ["tiers", "crops", "beams", "scanlines"]

var run_speed: float = 0.0

# Give endless mode a real background (.todo.md Scenery & Background
# Overhaul) - endless has no level_def.background_theme of its own, so it
# rotates through this curated handful instead of the full 12, biased toward
# palettes that don't read as tied to one specific level's story beat
# (skips corrupted_void/glitch_code_void's "glitch" flag, hyperspeed's no-
# cameo starkness) so any theme landed on feels like a reasonable generic
# backdrop rather than an out-of-context callback.
const ENDLESS_THEMES := ["sewer", "ohio", "colosseum", "grindset_gym", "zen_dojo", "pixel_farm", "dance_floor"]

var _layers: Array = [] # each: {"nodes": Array, "frac": float, "span": float}
var _theme_cfg: Dictionary = {}
var _t: float = 0.0
var _pulse_t: float = 0.0
var _saturation: float = 0.0
var _viewport_size: Vector2 = Vector2.ZERO

func setup(theme: String, viewport_size: Vector2) -> void:
	# Children carry their own explicit z_index (-30/-25/-20) - leave this
	# root node's own z_index at 0 (Node2D z_index is relative to parent by
	# default) so those values are the actual effective depth, not stacked
	# on top of a z_index set here too.
	_viewport_size = viewport_size
	_apply_theme(theme)

## Endless mode's periodic re-theme (main.gd ticks this by distance) and
## Level Mode's one-time setup() above both funnel through here - clears
## whatever layer/cameo nodes the previous theme built (mirrors
## LaneTrack.resize()'s same "pre-built Nodes, not re-read every frame"
## problem) and rebuilds fresh so a long endless run keeps introducing new
## "places" instead of looping one backdrop for the whole run.
func set_theme(theme: String) -> void:
	for entry in _layers:
		for node in entry.nodes:
			node.queue_free()
	_layers.clear()
	_apply_theme(theme)

func _apply_theme(theme: String) -> void:
	_theme_cfg = THEMES.get(theme, THEMES["sewer"])
	var shape: String = _theme_cfg.shape

	_build_layer(_theme_cfg.far, shape, _viewport_size, 0.2, 130.0, -30)
	_build_layer(_theme_cfg.mid, shape, _viewport_size, 0.5, 170.0, -25)
	_build_layer(_theme_cfg.near, "particles", _viewport_size, 0.8, 90.0, -20)

	for cameo_path in _theme_cfg.get("cameo", []):
		var tex: Texture2D = load(cameo_path)
		var sp := Sprite2D.new()
		sp.texture = tex
		sp.modulate = Color(1, 1, 1, 0.16)
		sp.scale = Vector2(1.5, 1.5)
		sp.z_index = -25
		sp.position = Vector2(randf_range(60, _viewport_size.x - 60), randf_range(-_viewport_size.y, 0))
		add_child(sp)
		var span: float = _viewport_size.y + 300.0
		_layers.append({"nodes": [sp], "frac": 0.35, "span": span})

func _build_layer(color: Color, shape: String, vp: Vector2, frac: float, spacing: float, z: int) -> void:
	var span: float = vp.y + spacing * 2.0
	var count: int = int(span / spacing) + 1
	var nodes: Array = []
	for i in range(count):
		var node := _make_shape_node(shape, color, vp)
		node.z_index = z
		var y: float = i * spacing + randf_range(-spacing * 0.2, spacing * 0.2)
		node.position.y = y
		add_child(node)
		nodes.append(node)
	_layers.append({"nodes": nodes, "frac": frac, "span": span})

## ColorRect is a Control, not a Node2D, so it can't be returned from this
## Node2D-typed function (and it has no business intercepting gameplay taps
## as a Control mixed into a Node2D tree anyway) - every rectangular shape
## below is a plain axis-aligned Polygon2D instead.
func _make_rect(w: float, h: float, color: Color, alpha: float) -> Polygon2D:
	var rect := Polygon2D.new()
	rect.color = Color(color, alpha)
	rect.polygon = PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)])
	return rect

func _make_shape_node(shape: String, color: Color, vp: Vector2) -> Node2D:
	if shape in BAND_SHAPES:
		var band := _make_rect(vp.x, randf_range(4.0, 12.0), color, randf_range(0.25, 0.5))
		band.position.x = 0.0
		return band

	var x: float = randf_range(20.0, vp.x - 20.0)
	match shape:
		"pipes":
			var rect := _make_rect(randf_range(14.0, 24.0), randf_range(40.0, 90.0), color, 0.6)
			rect.position = Vector2(x, 0)
			return rect
		"houses":
			var poly := Polygon2D.new()
			var w: float = randf_range(40.0, 90.0)
			var h: float = randf_range(50.0, 110.0)
			poly.color = Color(color, 0.7)
			poly.polygon = PackedVector2Array([Vector2(0, h), Vector2(0, h * 0.4), Vector2(w * 0.5, 0), Vector2(w, h * 0.4), Vector2(w, h)])
			poly.position = Vector2(x, 0)
			return poly
		"billboards":
			var rect2 := _make_rect(randf_range(60.0, 120.0), randf_range(30.0, 50.0), color, 0.55)
			rect2.position = Vector2(x, 0)
			return rect2
		"stalls":
			var rect3 := _make_rect(randf_range(50.0, 80.0), randf_range(60.0, 90.0), color, 0.6)
			rect3.position = Vector2(x, 0)
			return rect3
		"peaks":
			var poly2 := Polygon2D.new()
			var w2: float = randf_range(120.0, 220.0)
			var h2: float = randf_range(60.0, 130.0)
			poly2.color = Color(color, 0.55)
			poly2.polygon = PackedVector2Array([Vector2(0, h2), Vector2(w2 * 0.5, 0), Vector2(w2, h2)])
			poly2.position = Vector2(x - w2 * 0.5, 0)
			return poly2
		"streaks":
			var rect4 := _make_rect(randf_range(3.0, 6.0), randf_range(120.0, 260.0), color, 0.7)
			rect4.position = Vector2(x, 0)
			return rect4
		_: # "particles" (near layer) and any unmatched shape
			var circle := Sprite2D.new()
			var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
			img.fill(Color(color, 0.5))
			circle.texture = ImageTexture.create_from_image(img)
			circle.position = Vector2(x, 0)
			circle.scale = Vector2(randf_range(0.6, 1.8), randf_range(0.6, 1.8))
			return circle

func _process(delta: float) -> void:
	_t += delta
	for entry in _layers:
		var step: float = run_speed * entry.frac * delta
		for node in entry.nodes:
			node.position.y += step
			if node.position.y > entry.span:
				node.position.y -= entry.span

	if _theme_cfg.get("hue_cycle", false):
		var hue: float = fmod(_t * 0.05, 1.0)
		modulate = Color.from_hsv(hue, 0.15, 1.0)
	elif _saturation > 0.0:
		modulate = Color(1, 1, 1).lerp(Color(1.15, 1.05, 0.95), _saturation)
	else:
		modulate = Color(1, 1, 1)

	if _pulse_t > 0.0:
		_pulse_t -= delta
		var flash: float = clampf(_pulse_t / 0.25, 0.0, 1.0) * 0.35
		modulate = modulate.lightened(flash)

## Called from level-specific logic (e.g. a boss attack or a GLITCH event) to
## briefly brighten/jitter the whole backdrop in sync with that beat.
func pulse() -> void:
	_pulse_t = 0.25

## Make the lane surface itself less boring (.todo.md Scenery & Background
## Overhaul) - main.gd feeds this straight into LaneTrack.set_accent_color()
## so the ground's plank motif tints toward whichever theme is currently
## active instead of reading as a generic strip pasted on top of the scene.
func accent_color() -> Color:
	return _theme_cfg.get("near", Color(1, 1, 1))

## 0..1 - eases the backdrop toward a warmer/brighter grade, used by Level 7's
## last-15s sprint finish.
func set_saturation(t: float) -> void:
	_saturation = t
