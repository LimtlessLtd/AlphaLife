class_name RunnerPickup
extends RunnerEntity

## A collectible Aura coin. Spawner owns hit-resolution; this node is just
## the visual + data holder.
var amount: float = 1.0
var trail_length: float = 0.0 # > 0 when part of a coin stream (spawner.gd)
var stolen: bool = false # Level 6: this coin was claimed by the thief NPC
var shine: bool = false # Level 8: extra tell so it reads apart from decoys
# Level Mode reskin (level_defs.gd resource_color) - each level's themed
# currency reuses this same coin shape tinted differently rather than 12
# bespoke icons; white/opaque is a no-op tint so endless mode is unchanged.
var tint: Color = Color(1, 1, 1, 1)
var pulled: bool = false # Aura Magnet (.todo.md Shop Rework) - inside radius

var _shape: Sprite2D

func set_pulled(active: bool) -> void:
	if pulled == active:
		return
	pulled = active
	if _shape == null:
		return
	var base: Color = Color(1.0, 0.4, 0.4) if stolen else tint
	_shape.modulate = base * 1.7 if pulled else base

func _ready() -> void:
	if trail_length > 0.0:
		# Faint glowing connector reaching back to the previous coin in this
		# stream so the "path" reads at a glance instead of as loose coins.
		var trail := ColorRect.new()
		trail.size = Vector2(5, trail_length)
		trail.position = Vector2(-2.5, -trail_length)
		trail.color = Color(tint, 0.3)
		trail.mouse_filter = Control.MOUSE_FILTER_IGNORE
		trail.z_index = -1
		add_child(trail)

	var shape := Sprite2D.new()
	shape.texture = load("res://assets/sprites/pickup_aura.png")
	shape.centered = true
	shape.modulate = Color(1.0, 0.4, 0.4) if stolen else tint
	add_child(shape)
	_shape = shape

	if stolen:
		# Visual tell that this one's already claimed - fades out as it
		# scrolls, reading as "already being carried off" rather than a
		# normal collectible.
		var fade := create_tween()
		fade.tween_property(shape, "modulate:a", 0.35, 0.5)

	if shine:
		# Level 8: a bright periodic flash pass so the real pickup pops out
		# against the dimmer, static-modulate decoy NPCs drifting nearby.
		var flash := Sprite2D.new()
		flash.texture = shape.texture
		flash.centered = true
		flash.modulate = Color(1, 1, 1, 0)
		add_child(flash)
		var shine_tween := create_tween()
		shine_tween.set_loops()
		shine_tween.tween_property(flash, "modulate:a", 0.85, 0.25)
		shine_tween.tween_property(flash, "modulate:a", 0.0, 0.25)
		shine_tween.tween_interval(0.35)

	# Breathing pulse so pickups read as "grab me" rather than sitting flat.
	var tween := create_tween()
	tween.set_loops()
	tween.tween_property(shape, "scale", Vector2(1.2, 1.2), 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(shape, "scale", Vector2(1.0, 1.0), 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## Collected (not stolen): quick pop/fade + queue_free(), mirroring
## RunnerObstacle.play_hit_and_die() - fixes .todo.md's "collected pickups
## don't disappear" bug where a resolved coin kept scrolling until
## DESPAWN_MARGIN instead of vanishing on pickup like the +TAP burst implies.
func resolve_collect() -> void:
	var tween := create_tween()
	tween.tween_property(self, "scale", scale * 1.5, 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.14)
	tween.tween_callback(queue_free)
