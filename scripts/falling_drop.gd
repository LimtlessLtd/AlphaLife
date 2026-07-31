class_name FallingDrop
extends Node2D

## Falling Drops (.todo.md) - screen-wide, not lane-locked, always resolved
## by tapping (same input as pickups/projectiles/boss taps). Spawner owns
## spawn timing/hit-testing/lifetime; this node is just the visual + the
## fall_speed/kind data Spawner drives every frame.
enum Kind { GOOD, STINKY }

var kind: int = Kind.GOOD
var fall_speed: float = 120.0
var resolved: bool = false

var _shape: Node2D

func _ready() -> void:
	_shape = Node2D.new()
	add_child(_shape)

	if kind == Kind.GOOD:
		var glow := Polygon2D.new()
		glow.color = Color(0.4, 1.0, 0.55, 0.35)
		glow.polygon = _star_points(26.0)
		_shape.add_child(glow)
		var star := Polygon2D.new()
		star.color = Color(0.55, 1.0, 0.6)
		star.polygon = _star_points(18.0)
		_shape.add_child(star)
	else:
		var cloud := Polygon2D.new()
		cloud.color = Color(0.45, 0.35, 0.15)
		cloud.polygon = PackedVector2Array([
			Vector2(-20, 4), Vector2(-14, -10), Vector2(-2, -16), Vector2(10, -12),
			Vector2(20, -2), Vector2(18, 10), Vector2(-16, 12),
		])
		_shape.add_child(cloud)
		var wobble := create_tween()
		wobble.set_loops()
		wobble.tween_property(_shape, "rotation", 0.12, 0.3).set_trans(Tween.TRANS_SINE)
		wobble.tween_property(_shape, "rotation", -0.12, 0.3).set_trans(Tween.TRANS_SINE)

	var pulse := create_tween()
	pulse.set_loops()
	pulse.tween_property(_shape, "scale", Vector2(1.15, 1.15), 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	pulse.tween_property(_shape, "scale", Vector2(1.0, 1.0), 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _star_points(r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(10):
		var ang: float = -PI / 2.0 + i * PI / 5.0
		var rad: float = r if i % 2 == 0 else r * 0.45
		pts.append(Vector2(cos(ang), sin(ang)) * rad)
	return pts

## Tapped (good) or tapped-before-landing (stinky) - both resolve the same
## visual way, main.gd's spawner.drop_collected handler decides the reward.
func resolve() -> void:
	if resolved:
		return
	resolved = true
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(1.8, 1.8), 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.2)
	tween.tween_callback(queue_free)
