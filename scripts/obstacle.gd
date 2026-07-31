class_name RunnerObstacle
extends RunnerEntity

## LOW obstacles must be jumped over. HIGH obstacles must be slid under.
## Spawner owns hit-resolution; this node is just the visual + data holder.
enum Kind { LOW, HIGH }

var kind: int = Kind.LOW
# Level Mode reskins (level_defs.gd enemy_low/enemy_high) - defaults match
# endless mode's original shared obstacle shapes exactly, so leaving these
# unset changes nothing.
var sprite_low: String = "res://assets/sprites/obstacle_low.svg"
var sprite_high: String = "res://assets/sprites/obstacle_high.svg"

var _shape: Sprite2D
var _pulse_tween: Tween

func _ready() -> void:
	_shape = Sprite2D.new()
	_shape.centered = false
	var label_y: float
	if kind == Kind.LOW:
		_shape.texture = load(sprite_low)
		_shape.position = Vector2(-35, 0)
		label_y = -16
	else:
		_shape.texture = load(sprite_high)
		_shape.position = Vector2(-35, -80)
		label_y = -96
	add_child(_shape)

	var label := Label.new()
	label.text = "JUMP" if kind == Kind.LOW else "SLIDE"
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_font_size_override("font_size", 12)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.position = Vector2(-18, label_y)
	add_child(label)

	# Warning pulse - brighter/darker so incoming obstacles read as urgent
	# instead of a static block, especially at the higher run speeds.
	_pulse_tween = create_tween()
	_pulse_tween.set_loops()
	_pulse_tween.tween_property(_shape, "modulate", Color(1.6, 1.6, 1.6), 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_pulse_tween.tween_property(_shape, "modulate", Color(1, 1, 1), 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## Failed dodge: squash/flash/burst the obstacle itself, then free it, instead
## of leaving it to scroll on untouched until DESPAWN_MARGIN.
func play_hit_and_die() -> void:
	if _pulse_tween:
		_pulse_tween.kill()

	var burst := CPUParticles2D.new()
	get_parent().add_child(burst)
	burst.global_position = global_position
	burst.emitting = true
	burst.one_shot = true
	burst.amount = 18
	burst.lifetime = 0.4
	burst.explosiveness = 1.0
	burst.direction = Vector2.UP
	burst.spread = 180.0
	burst.gravity = Vector2(0, 500)
	burst.initial_velocity_min = 60.0
	burst.initial_velocity_max = 180.0
	burst.scale_amount_min = 2.5
	burst.scale_amount_max = 5.0
	burst.color = Color(1.0, 0.3, 0.2)
	get_tree().create_timer(0.5).timeout.connect(burst.queue_free)

	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(1.6, 1.6), 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(self, "modulate", Color(1.4, 1.4, 1.4, 0.0), 0.24)
	tween.tween_callback(queue_free)
