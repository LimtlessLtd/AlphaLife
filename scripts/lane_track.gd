class_name LaneTrack
extends Node2D

## Purely visual, non-interactive scrolling ground: alternating lane bands,
## divider lines, and recycled horizontal "speed rungs" that scroll at
## run_speed - sells forward motion and lane boundaries even though the
## camera itself never moves. Drawn behind runner/obstacles/pickups via a
## negative z_index; main.gd drives run_speed the same way it drives Spawner.

const RUNG_SPACING := 120.0
const RUNG_HEIGHT := 10.0
const LANE_WIDTH := 170.0
# Mirrors main.gd's RUN_SPEED_START/RUN_SPEED_MAX - only used here to
# normalize how "hyped" the background chaos pulse should read.
const SPEED_MIN := 520.0
const SPEED_MAX := 1300.0

var run_speed: float = 0.0

var _rungs: Array = []
var _dividers: Array = []
var _bands: Array = [] # each: {"node": ColorRect, "base": Color}
var _rung_span: float = 0.0
var _t: float = 0.0
var _viewport_size: Vector2 = Vector2.ZERO
var _accent_color: Color = Color(1, 1, 1)

func setup(lane_xs: Array, viewport_size: Vector2) -> void:
	z_index = -10
	_viewport_size = viewport_size
	_build_lanes(lane_xs)

## Make the lane surface itself less boring (.todo.md Scenery & Background
## Overhaul) - main.gd feeds this LevelBackground.accent_color() right after
## building/rotating the backdrop, so the plank motif's tint reads as part
## of the same scene rather than a generic 3-lane strip pasted on top of it.
## Live-recolors existing planks in place - no full rebuild needed.
func set_accent_color(color: Color) -> void:
	_accent_color = color
	for rung in _rungs:
		if rung.has_meta("is_plank"):
			rung.color = Color(_accent_color, 0.22)

## 5-Lane Expansion (.todo.md Crazy Power-ups) - rebuilds bands/dividers/
## rungs for a new lane_xs (3 <-> 5 entries) without disturbing run_speed or
## the divider-glow timer, both Node-level state independent of lane count.
func resize(lane_xs: Array) -> void:
	for entry in _bands:
		entry["node"].queue_free()
	_bands.clear()
	for divider in _dividers:
		divider.queue_free()
	_dividers.clear()
	for rung in _rungs:
		rung.queue_free()
	_rungs.clear()
	_build_lanes(lane_xs)

func _build_lanes(lane_xs: Array) -> void:
	# Bands/rungs shrink to fit whatever gap lane_xs actually leaves between
	# entries (LANE_WIDTH assumes 3 lanes' worth of spacing) so 5 narrower
	# lanes never visually overlap into each other.
	var spacing: float = LANE_WIDTH
	for i in range(lane_xs.size() - 1):
		spacing = minf(spacing, lane_xs[i + 1] - lane_xs[i])
	var lane_width: float = minf(LANE_WIDTH, spacing - 8.0)

	for i in range(lane_xs.size()):
		var band := ColorRect.new()
		band.size = Vector2(lane_width, _viewport_size.y)
		band.position = Vector2(lane_xs[i] - lane_width / 2.0, 0)
		var base_color: Color = Color(0.16, 0.16, 0.2) if i % 2 == 0 else Color(0.13, 0.13, 0.17)
		band.color = base_color
		band.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(band)
		_bands.append({"node": band, "base": base_color})

	for i in range(lane_xs.size() - 1):
		var mid_x: float = (lane_xs[i] + lane_xs[i + 1]) / 2.0
		var divider := ColorRect.new()
		divider.size = Vector2(3, _viewport_size.y)
		divider.position = Vector2(mid_x - 1.5, 0)
		divider.color = Color(1, 1, 1, 0.12)
		divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(divider)
		_dividers.append(divider)

	# Repeating plank motif (.todo.md Scenery & Background Overhaul) - richer
	# than a single flat translucent bar: a wide accent-tinted "plank" body
	# plus a thin bright top edge reading as a beveled seam, so the ground
	# sells depth/texture instead of just marking distance.
	var rung_count: int = int(_viewport_size.y / RUNG_SPACING) + 2
	_rung_span = rung_count * RUNG_SPACING
	for lane_x in lane_xs:
		for r in range(rung_count):
			var plank := ColorRect.new()
			plank.size = Vector2(lane_width - 24.0, RUNG_HEIGHT)
			plank.position = Vector2(lane_x - (lane_width - 24.0) / 2.0, r * RUNG_SPACING)
			plank.color = Color(_accent_color, 0.22)
			plank.set_meta("is_plank", true)
			plank.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(plank)
			_rungs.append(plank)

			var edge := ColorRect.new()
			edge.size = Vector2(lane_width - 24.0, 2.0)
			edge.position = Vector2(lane_x - (lane_width - 24.0) / 2.0, r * RUNG_SPACING - 2.0)
			edge.color = Color(1, 1, 1, 0.18)
			edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(edge)
			_rungs.append(edge)

func _process(delta: float) -> void:
	var step: float = run_speed * delta
	for rung in _rungs:
		rung.position.y += step
		if rung.position.y > _rung_span:
			rung.position.y -= _rung_span

	# Subtle divider glow so the track has some life even when nothing's
	# scrolling through a given lane at the moment.
	_t += delta
	var glow: float = 0.12 + sin(_t * 3.0) * 0.06
	for divider in _dividers:
		divider.color.a = glow

	# Background chaos pass (item 7, .todo.md): the higher run_speed climbs,
	# the more the lane bands wash through a cycling hue - sells "getting
	# more unhinged" even when nothing's actively spawning.
	var intensity: float = clampf((run_speed - SPEED_MIN) / (SPEED_MAX - SPEED_MIN), 0.0, 1.0)
	if intensity > 0.0:
		var hue: float = fmod(_t * 0.08, 1.0)
		var cycle_color: Color = Color.from_hsv(hue, 0.6, 0.5)
		for entry in _bands:
			var band: ColorRect = entry["node"]
			var base: Color = entry["base"]
			band.color = base.lerp(cycle_color, intensity * 0.5)
	else:
		for entry in _bands:
			var band2: ColorRect = entry["node"]
			band2.color = entry["base"]
