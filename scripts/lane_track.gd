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

func setup(lane_xs: Array, viewport_size: Vector2) -> void:
	z_index = -10

	for i in range(lane_xs.size()):
		var band := ColorRect.new()
		band.size = Vector2(LANE_WIDTH, viewport_size.y)
		band.position = Vector2(lane_xs[i] - LANE_WIDTH / 2.0, 0)
		var base_color: Color = Color(0.16, 0.16, 0.2) if i % 2 == 0 else Color(0.13, 0.13, 0.17)
		band.color = base_color
		band.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(band)
		_bands.append({"node": band, "base": base_color})

	for i in range(lane_xs.size() - 1):
		var mid_x: float = (lane_xs[i] + lane_xs[i + 1]) / 2.0
		var divider := ColorRect.new()
		divider.size = Vector2(3, viewport_size.y)
		divider.position = Vector2(mid_x - 1.5, 0)
		divider.color = Color(1, 1, 1, 0.12)
		divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(divider)
		_dividers.append(divider)

	var rung_count: int = int(viewport_size.y / RUNG_SPACING) + 2
	_rung_span = rung_count * RUNG_SPACING
	for lane_x in lane_xs:
		for r in range(rung_count):
			var rung := ColorRect.new()
			rung.size = Vector2(LANE_WIDTH - 24.0, RUNG_HEIGHT)
			rung.position = Vector2(lane_x - (LANE_WIDTH - 24.0) / 2.0, r * RUNG_SPACING)
			rung.color = Color(1, 1, 1, 0.07)
			rung.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(rung)
			_rungs.append(rung)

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
