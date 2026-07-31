class_name Missile
extends Node2D

## Cross-cutting hazard (see .todo.md "missile intercepts"): flies in from
## off-lane toward the runner's current position and must be tapped/clicked
## directly before it lands, instead of dodged with jump/slide/lane-switch -
## inverts the bonus-tap loop (runner.tapped) into a must-tap-to-survive one.
## Spawner owns spawning/lifetime bookkeeping; this node just animates
## itself and reports what happened via signals.

signal intercepted
signal landed

const INTERCEPT_RADIUS := 55.0
const TELEGRAPH_TIME := 0.4
const FLIGHT_TIME := 1.1

var resolved: bool = false

var _target_runner: Runner
var _start_pos: Vector2
var _t: float = 0.0
var _homing: bool = false
var _visual: Node2D
var _warn_label: Label
var _trail_t: float = 0.0

func setup(start_pos: Vector2, target_runner: Runner) -> void:
	_start_pos = start_pos
	_target_runner = target_runner
	position = start_pos

func _ready() -> void:
	_visual = Node2D.new()
	add_child(_visual)

	var body := Polygon2D.new()
	body.color = Color(1.0, 0.25, 0.15)
	body.polygon = PackedVector2Array([Vector2(0, -20), Vector2(12, 10), Vector2(0, 4), Vector2(-12, 10)])
	_visual.add_child(body)

	var glow := Polygon2D.new()
	glow.color = Color(1.0, 0.5, 0.2, 0.4)
	glow.polygon = PackedVector2Array([Vector2(0, -26), Vector2(18, 14), Vector2(0, 6), Vector2(-18, 14)])
	glow.z_index = -1
	_visual.add_child(glow)

	_warn_label = Label.new()
	_warn_label.text = "!"
	_warn_label.add_theme_font_size_override("font_size", 28)
	_warn_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.2))
	_warn_label.position = Vector2(-8, -60)
	add_child(_warn_label)

	var pulse := create_tween()
	pulse.set_loops()
	pulse.tween_property(_warn_label, "scale", Vector2(1.4, 1.4), 0.12).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(_warn_label, "scale", Vector2(1.0, 1.0), 0.12).set_trans(Tween.TRANS_SINE)

	SFX.play_projectile_telegraph()

func _process(delta: float) -> void:
	if resolved:
		return
	_t += delta
	if not _homing:
		if _t >= TELEGRAPH_TIME:
			_homing = true
			_t = 0.0
			_warn_label.visible = false
		return

	if not is_instance_valid(_target_runner):
		_land()
		return

	var progress: float = clampf(_t / FLIGHT_TIME, 0.0, 1.0)
	position = _start_pos.lerp(_target_runner.global_position + Vector2(0, -60), progress)
	_visual.rotation = position.angle_to_point(_target_runner.global_position) + PI / 2.0

	_trail_t += delta
	if _trail_t >= 0.04:
		_trail_t = 0.0
		_spawn_trail_puff()

	if progress >= 1.0:
		_land()

func _spawn_trail_puff() -> void:
	var puff := Polygon2D.new()
	puff.color = Color(1.0, 0.6, 0.2, 0.5)
	var r: float = randf_range(3.0, 6.0)
	puff.polygon = PackedVector2Array([Vector2(-r, -r), Vector2(r, -r), Vector2(r, r), Vector2(-r, r)])
	puff.global_position = global_position
	get_parent().add_child(puff)
	var tween := puff.create_tween()
	tween.tween_property(puff, "modulate:a", 0.0, 0.3)
	tween.tween_callback(puff.queue_free)

func _land() -> void:
	if resolved:
		return
	resolved = true
	landed.emit()
	queue_free()

func intercept() -> void:
	if resolved:
		return
	resolved = true
	intercepted.emit()
	var tween := create_tween()
	tween.tween_property(_visual, "scale", Vector2(1.9, 1.9), 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.18)
	tween.tween_callback(queue_free)
