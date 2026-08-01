class_name SpaceSpawner
extends Node

## Secret Level 13 - Space World's obstacle/pickup loop (.todo.md Secret
## Level 13 - "Space World reskin... its own resource currency and obstacle
## set"). Genuinely different shape from spawner.gd: no lanes, no hit-band Y
## line - "space junk" and pickups drift in straight lines from a random
## screen edge with their own velocity vector, resolved by a circular
## proximity check against SpaceRunner's current position every frame
## instead of a lane-index-plus-Y-band test.

signal pickup_collected(amount: float)
signal junk_hit

const SPAWN_INTERVAL_START := 1.1
const SPAWN_INTERVAL_MIN := 0.4
const JUNK_SPEED_MIN := 90.0
const JUNK_SPEED_MAX := 220.0
const JUNK_CHANCE := 0.55 # else a pickup
const HIT_RADIUS := 30.0
const PICKUP_RADIUS := 34.0
const PICKUP_AMOUNT := 1.15
const DESPAWN_MARGIN := 120.0
const EDGE_OFFSET := 40.0

const JUNK_SPRITES := [
	"res://assets/sprites/space_ballerina_cappuccina.png",
	"res://assets/sprites/space_chimpanzini_bananini.png",
	"res://assets/sprites/space_cappuccino_assassino.png",
	"res://assets/sprites/space_tung_tung_sahur.png",
]

var run_progress: float = 0.0 # 0..1 - space_world.gd-owned, elapsed/duration
var ship: SpaceRunner = null

var _vp_size: Vector2 = Vector2.ZERO
var _timer: Timer
var _active_junk: Array = [] # each: {"node": Sprite2D, "vel": Vector2}
var _active_pickups: Array = [] # each: {"node": Sprite2D, "vel": Vector2}

func setup(vp_size: Vector2, p_ship: SpaceRunner) -> void:
	_vp_size = vp_size
	ship = p_ship
	_timer = Timer.new()
	_timer.one_shot = true
	add_child(_timer)
	_timer.timeout.connect(_on_timer_timeout)
	_schedule_next()

func _interval() -> float:
	return lerpf(SPAWN_INTERVAL_START, SPAWN_INTERVAL_MIN, clampf(run_progress, 0.0, 1.0))

func _schedule_next() -> void:
	_timer.start(_interval())

func _on_timer_timeout() -> void:
	_spawn_one()
	_schedule_next()

## A point just outside one of the four screen edges - "obstacles drifting
## in from any edge, not just top-of-screen" per the design note.
func _edge_spawn_point() -> Vector2:
	match randi() % 4:
		0:
			return Vector2(randf_range(0.0, _vp_size.x), -EDGE_OFFSET)
		1:
			return Vector2(randf_range(0.0, _vp_size.x), _vp_size.y + EDGE_OFFSET)
		2:
			return Vector2(-EDGE_OFFSET, randf_range(0.0, _vp_size.y))
		_:
			return Vector2(_vp_size.x + EDGE_OFFSET, randf_range(0.0, _vp_size.y))

func _spawn_one() -> void:
	var start: Vector2 = _edge_spawn_point()
	# Aimed generally across the play area (a random point well inside the
	# screen, not straight at the ship) - avoidability is about reading a
	# drift line and choosing where to be, not dodging a guaranteed-to-
	# threaten homing shot.
	var aim := Vector2(randf_range(_vp_size.x * 0.15, _vp_size.x * 0.85), randf_range(_vp_size.y * 0.15, _vp_size.y * 0.85))
	var dir: Vector2 = (aim - start).normalized()
	var speed: float = randf_range(JUNK_SPEED_MIN, JUNK_SPEED_MAX)

	if randf() < JUNK_CHANCE:
		var junk := Sprite2D.new()
		junk.texture = load(JUNK_SPRITES[randi() % JUNK_SPRITES.size()])
		junk.position = start
		junk.rotation = dir.angle() + PI / 2.0
		add_child(junk)
		_active_junk.append({"node": junk, "vel": dir * speed})
	else:
		var pickup := Sprite2D.new()
		pickup.texture = load("res://assets/sprites/pickup_aura.png")
		pickup.position = start
		add_child(pickup)
		_active_pickups.append({"node": pickup, "vel": dir * speed * 0.6})

func _process(delta: float) -> void:
	for i in range(_active_junk.size() - 1, -1, -1):
		var entry: Dictionary = _active_junk[i]
		var node: Sprite2D = entry["node"]
		if not is_instance_valid(node):
			_active_junk.remove_at(i)
			continue
		node.position += entry["vel"] * delta
		if _off_screen(node.position):
			node.queue_free()
			_active_junk.remove_at(i)
			continue
		if node.position.distance_to(ship.position) <= HIT_RADIUS:
			node.queue_free()
			_active_junk.remove_at(i)
			junk_hit.emit()

	for i in range(_active_pickups.size() - 1, -1, -1):
		var entry: Dictionary = _active_pickups[i]
		var node: Sprite2D = entry["node"]
		if not is_instance_valid(node):
			_active_pickups.remove_at(i)
			continue
		node.position += entry["vel"] * delta
		if _off_screen(node.position):
			node.queue_free()
			_active_pickups.remove_at(i)
			continue
		if node.position.distance_to(ship.position) <= PICKUP_RADIUS:
			node.queue_free()
			_active_pickups.remove_at(i)
			pickup_collected.emit(PICKUP_AMOUNT)

func _off_screen(pos: Vector2) -> bool:
	return pos.x < -DESPAWN_MARGIN or pos.x > _vp_size.x + DESPAWN_MARGIN or pos.y < -DESPAWN_MARGIN or pos.y > _vp_size.y + DESPAWN_MARGIN

## Mirrors spawner.gd's stop_and_clear() - called once on level end so
## nothing keeps drifting/spawning behind the result card.
func stop_and_clear() -> void:
	_timer.stop()
	set_process(false)
	for entry in _active_junk:
		if is_instance_valid(entry["node"]):
			entry["node"].queue_free()
	_active_junk.clear()
	for entry in _active_pickups:
		if is_instance_valid(entry["node"]):
			entry["node"].queue_free()
	_active_pickups.clear()
