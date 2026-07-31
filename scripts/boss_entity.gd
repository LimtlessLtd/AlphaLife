class_name BossEntity
extends Node2D

## Reusable multi-phase boss (see .todo.md "boss entities") instead of a
## one-off script per boss level - Level 4's Gyat Golem and Level 12's
## Algorithm are both instances of this, differing only by sprite/HP/timing/
## flood_lanes. Phase loop: telegraph (warning beat) -> dodge (forces a real
## jump/slide/lane-switch via Spawner's normal obstacle hit-test - no damage
## input accepted) -> vulnerable (tap/click the boss sprite to drain HP) ->
## repeat until HP hits 0.
##
## Simplification: rather than the boss's own body scrolling down a lane and
## needing to be "reached", it hovers above the track and drives Spawner to
## force real lane obstacles during its dodge phase - if any obstacle_hit
## lands in that window, that reads as "the attack connected" and fails the
## level (levels 4/12 have no fail_limit otherwise), same stakes as the
## original "without one reaching the runner" framing with far less new
## hit-test machinery.

signal defeated
signal attack_connected
signal damaged

const TELEGRAPH_TIME := 1.0
const DODGE_TIME := 2.2
const VULNERABLE_TIME := 2.8
const TAP_RADIUS := 100.0
const TAP_DAMAGE := 2.0

enum Phase { TELEGRAPH, DODGE, VULNERABLE, DEFEATED }

var max_hp: float = 20.0
var hp: float = 20.0
var flood_lanes: bool = false

var phase: int = Phase.TELEGRAPH
var _lane_xs: Array = []
var _spawner: Spawner
var _main: Node
var _sprite: Sprite2D
var _t: float = 0.0
var _fails_at_dodge_start: float = 0.0

func setup(lane_xs: Array, spawner: Spawner, main: Node, sprite_path: String, p_max_hp: float, p_flood_lanes: bool = false) -> void:
	_lane_xs = lane_xs
	_spawner = spawner
	_main = main
	max_hp = p_max_hp
	hp = p_max_hp
	flood_lanes = p_flood_lanes
	position = Vector2(lane_xs[1], 190)

	_sprite = Sprite2D.new()
	_sprite.texture = load(sprite_path)
	_sprite.scale = Vector2(2.4, 2.4)
	add_child(_sprite)
	_enter_telegraph()

func _enter_telegraph() -> void:
	phase = Phase.TELEGRAPH
	_t = 0.0
	_sprite.modulate = Color(1, 1, 1)
	var tween := create_tween()
	tween.set_loops(3)
	tween.tween_property(_sprite, "modulate", Color(1.7, 0.55, 0.5), 0.15)
	tween.tween_property(_sprite, "modulate", Color(1, 1, 1), 0.15)

func _enter_dodge() -> void:
	phase = Phase.DODGE
	_t = 0.0
	_sprite.modulate = Color(1, 1, 1)
	_fails_at_dodge_start = _main.total_fails
	if flood_lanes:
		var safe_lane: int = randi() % _lane_xs.size()
		for l in range(_lane_xs.size()):
			if l != safe_lane:
				_spawner.spawn_forced_obstacle(l, randi() % 2 == 0)
	else:
		_spawner.spawn_forced_obstacle(randi() % _lane_xs.size(), randi() % 2 == 0)

func _enter_vulnerable() -> void:
	phase = Phase.VULNERABLE
	_t = 0.0

func _process(delta: float) -> void:
	if phase == Phase.DEFEATED:
		return
	_t += delta
	match phase:
		Phase.TELEGRAPH:
			if _t >= TELEGRAPH_TIME:
				_enter_dodge()
		Phase.DODGE:
			if _t >= DODGE_TIME:
				if _main.total_fails > _fails_at_dodge_start:
					attack_connected.emit()
					queue_free()
					return
				_enter_vulnerable()
		Phase.VULNERABLE:
			var pulse: float = 1.0 + sin(_t * 10.0) * 0.08
			_sprite.modulate = Color(1.4, 1.4, 0.4)
			_sprite.scale = Vector2(2.4, 2.4) * pulse
			if _t >= VULNERABLE_TIME:
				_enter_telegraph()

func try_tap(screen_pos: Vector2) -> bool:
	if phase != Phase.VULNERABLE:
		return false
	if global_position.distance_to(screen_pos) > TAP_RADIUS:
		return false
	hp = maxf(0.0, hp - TAP_DAMAGE)
	damaged.emit()
	SFX.play_vine_boom()
	var tween := create_tween()
	tween.tween_property(_sprite, "scale", _sprite.scale * 1.2, 0.05)
	tween.tween_property(_sprite, "scale", _sprite.scale, 0.08)
	if hp <= 0.0:
		_defeat()
	return true

func _defeat() -> void:
	phase = Phase.DEFEATED
	defeated.emit()
	var tween := create_tween()
	tween.tween_property(_sprite, "scale", Vector2.ZERO, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)
