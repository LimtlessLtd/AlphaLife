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
const PICKUP_CHANCE := 0.5
const LOW_OBSTACLE_CHANCE := 0.25 # cumulative: 0.5-0.75
# everything else (0.75-1.0) is a HIGH obstacle

# Coin-stream tuning (item 2, .todo.md): pickups form a short flowing ribbon
# down one lane instead of fully independent single coins, so a distracted
# player has a visible "path" to follow without thinking.
const STREAM_MIN_LEN := 3
const STREAM_MAX_LEN := 6
const STREAM_START_CHANCE := 0.4
const STREAM_END_OBSTACLE_CHANCE := 0.55 # route the tail of a stream into a skill check

var lane_xs: Array = []
var hit_y: float = 500.0
var run_speed: float = 400.0
var runner: Runner = null

var _active: Array[RunnerEntity] = []
var _timer: Timer
var _stream_lane: int = -1
var _stream_remaining: int = 0
var _stream_end_obstacle_lane: int = -1

func setup(p_lane_xs: Array, p_hit_y: float, p_runner: Runner) -> void:
	lane_xs = p_lane_xs
	hit_y = p_hit_y
	runner = p_runner
	_timer = Timer.new()
	_timer.one_shot = true
	add_child(_timer)
	_timer.timeout.connect(_on_timer_timeout)
	_schedule_next()

func _interval() -> float:
	# Spawn interval shrinks as run_speed climbs - the difficulty ramp lives
	# entirely in main.gd's run_speed value, this just reacts to it.
	return clampf(0.85 - run_speed / 1300.0, 0.2, 0.85)

func _schedule_next() -> void:
	_timer.start(_interval())

func _on_timer_timeout() -> void:
	_spawn_one()
	_schedule_next()

func _spawn_one() -> void:
	# Tail of a finished stream can route straight into an obstacle in that
	# same lane, so following the coin trail forces a jump/slide right as
	# you collect instead of always being the safe lane.
	if _stream_end_obstacle_lane >= 0:
		var forced_lane: int = _stream_end_obstacle_lane
		_stream_end_obstacle_lane = -1
		_spawn_obstacle(forced_lane, randi() % 2 == 0)
		return

	if _stream_remaining > 0:
		_stream_remaining -= 1
		_spawn_pickup(_stream_lane, true)
		if _stream_remaining == 0 and randf() < STREAM_END_OBSTACLE_CHANCE:
			_stream_end_obstacle_lane = _stream_lane
		return

	var lane: int = randi() % lane_xs.size()
	var roll: float = randf()
	if roll < PICKUP_CHANCE:
		if randf() < STREAM_START_CHANCE:
			_stream_lane = lane
			_stream_remaining = randi_range(STREAM_MIN_LEN, STREAM_MAX_LEN) - 1
		_spawn_pickup(lane, false)
	elif roll < PICKUP_CHANCE + LOW_OBSTACLE_CHANCE:
		_spawn_obstacle(lane, false)
	else:
		_spawn_obstacle(lane, true)

func _spawn_pickup(lane: int, trailing: bool) -> void:
	var pickup := RunnerPickup.new()
	pickup.lane = lane
	pickup.amount = 1.0
	if trailing:
		# Faint connector reaching back toward the previous coin in this
		# stream, spaced to match how far apart same-lane spawns land.
		pickup.trail_length = _interval() * run_speed
	pickup.position = Vector2(lane_xs[lane], SPAWN_Y)
	add_child(pickup)
	_active.append(pickup)

func _spawn_obstacle(lane: int, is_high: bool) -> void:
	var obstacle := RunnerObstacle.new()
	obstacle.kind = RunnerObstacle.Kind.HIGH if is_high else RunnerObstacle.Kind.LOW
	obstacle.lane = lane
	obstacle.position = Vector2(lane_xs[lane], SPAWN_Y)
	add_child(obstacle)
	_active.append(obstacle)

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
			node.play_hit_and_die()
