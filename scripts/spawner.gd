class_name Spawner
extends Node

## Spawns pickups/obstacles above the screen, scrolls them down, and resolves
## hits against the Runner's current lane + jump/slide state when they cross
## the hit band. Centralizing resolution here means every obstacle/pickup
## reuses the exact same hit-test instead of each entity checking itself.

signal pickup_collected(amount: float)
signal obstacle_hit

const SPAWN_Y := -60.0
const HIT_BAND := 55.0
const DESPAWN_MARGIN := 250.0
const PICKUP_CHANCE := 0.45
const LOW_OBSTACLE_CHANCE := 0.27 # cumulative: 0.45-0.72
# everything else (0.72-1.0) is a HIGH obstacle

var lane_xs: Array = []
var hit_y: float = 500.0
var run_speed: float = 400.0
var runner: Runner = null

var _active: Array[RunnerEntity] = []
var _timer: Timer

func setup(p_lane_xs: Array, p_hit_y: float, p_runner: Runner) -> void:
	lane_xs = p_lane_xs
	hit_y = p_hit_y
	runner = p_runner
	_timer = Timer.new()
	_timer.one_shot = true
	add_child(_timer)
	_timer.timeout.connect(_on_timer_timeout)
	_schedule_next()

func _schedule_next() -> void:
	# Spawn interval shrinks as run_speed climbs - the difficulty ramp lives
	# entirely in main.gd's run_speed value, this just reacts to it.
	var interval: float = clampf(0.85 - run_speed / 1300.0, 0.2, 0.85)
	_timer.start(interval)

func _on_timer_timeout() -> void:
	_spawn_one()
	_schedule_next()

func _spawn_one() -> void:
	var lane: int = randi() % lane_xs.size()
	var roll: float = randf()
	var node: RunnerEntity
	if roll < PICKUP_CHANCE:
		var pickup := RunnerPickup.new()
		pickup.lane = lane
		pickup.amount = 1.0
		node = pickup
	elif roll < PICKUP_CHANCE + LOW_OBSTACLE_CHANCE:
		var obstacle := RunnerObstacle.new()
		obstacle.kind = RunnerObstacle.Kind.LOW
		obstacle.lane = lane
		node = obstacle
	else:
		var obstacle2 := RunnerObstacle.new()
		obstacle2.kind = RunnerObstacle.Kind.HIGH
		obstacle2.lane = lane
		node = obstacle2
	node.position = Vector2(lane_xs[lane], SPAWN_Y)
	add_child(node)
	_active.append(node)

func _process(delta: float) -> void:
	for i in range(_active.size() - 1, -1, -1):
		var node = _active[i]
		if not is_instance_valid(node):
			_active.remove_at(i)
			continue
		node.position.y += run_speed * delta
		if not node.resolved and node.position.y >= hit_y - HIT_BAND and node.position.y <= hit_y + HIT_BAND:
			node.resolved = true
			_resolve(node)
		if node.position.y > hit_y + DESPAWN_MARGIN:
			node.queue_free()
			_active.remove_at(i)

func _resolve(node: Node2D) -> void:
	if node.lane != runner.lane:
		return
	if node is RunnerPickup:
		pickup_collected.emit(node.amount)
	else:
		var dodged: bool = (node.kind == RunnerObstacle.Kind.LOW and runner.is_jumping) or \
			(node.kind == RunnerObstacle.Kind.HIGH and runner.is_sliding)
		if not dodged:
			obstacle_hit.emit()
