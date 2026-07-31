class_name DefenderCompanion
extends Node2D

## Persistent hover companion for one owned copy of a Defender (see .todo.md
## "Shop Rework - Defenders"). Purely a visual + cooldown-timer holder -
## main.gd's _update_defenders() drives positioning/cooldown every frame (so
## formation math always reflects the current owned count, not whatever was
## true when this node was created) and decides what "ready" means for this
## companion's trigger kind: main.gd actively spends "projectile" companions
## via Spawner.auto_intercept_one(), while "obstacle" companions just sit
## ready until main.gd._on_obstacle_hit() consumes one reactively.

var trigger: String = "projectile"
var base_cooldown: float = 60.0 # the "real" cooldown from tier - set_tier() updates this
var full_cooldown: float = 60.0 # currently-active cooldown - equals base_cooldown unless boosted
var boosted: bool = false
var disabled: bool = false # Falling Drops "stinky" landing (.todo.md) - greys out, ring frozen

var _cooldown_t: float = 0.0
var _runner: Runner
var _icon: Sprite2D
var _off_label: Label

func setup(def: Dictionary, p_runner: Runner, p_full_cooldown: float) -> void:
	trigger = def.trigger
	_runner = p_runner
	base_cooldown = maxf(p_full_cooldown, 0.1)
	full_cooldown = base_cooldown
	_cooldown_t = full_cooldown * 0.5 # not instantly ready, but not a full wait either

	_icon = Sprite2D.new()
	_icon.texture = load(def.icon)
	_icon.scale = Vector2(0.5, 0.5)
	add_child(_icon)

	_off_label = Label.new()
	_off_label.text = "OFF"
	_off_label.add_theme_font_size_override("font_size", 12)
	_off_label.add_theme_color_override("font_color", Color(1.0, 0.4, 0.4))
	_off_label.position = Vector2(-14, -34)
	_off_label.visible = false
	add_child(_off_label)

## Tier-ups apply to every owned copy at once and refresh them as a reward.
func set_tier(p_full_cooldown: float) -> void:
	base_cooldown = maxf(p_full_cooldown, 0.1)
	if not boosted:
		full_cooldown = base_cooldown
	_cooldown_t = 0.0

## Falling Drops "good" reward (.todo.md) - a temporary tier-up, expressed as
## an explicit override cooldown (main.gd already knows the real tier table)
## rather than making this node tier-aware itself.
func set_boost(active: bool, boosted_cooldown: float = 0.0) -> void:
	boosted = active
	full_cooldown = maxf(boosted_cooldown, 0.1) if active else base_cooldown
	_icon.modulate = Color(1.5, 1.5, 1.0) if active and not disabled else (Color(0.4, 0.4, 0.4) if disabled else Color(1, 1, 1))

## Falling Drops "stinky" landing (.todo.md) - freezes the cooldown ring and
## greys the companion out instead of letting it keep working.
func set_disabled(active: bool) -> void:
	disabled = active
	_off_label.visible = active
	_icon.modulate = Color(0.4, 0.4, 0.4) if active else (Color(1.5, 1.5, 1.0) if boosted else Color(1, 1, 1))

func is_ready() -> bool:
	return not disabled and _cooldown_t <= 0.0

func consume() -> void:
	_cooldown_t = full_cooldown
	var pulse := create_tween()
	pulse.tween_property(_icon, "scale", Vector2(0.75, 0.75), 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pulse.tween_property(_icon, "scale", Vector2(0.5, 0.5), 0.15)

## row_index separates companion types (NPC Goy vs NPC Bodyguard, etc) into
## their own hover row so multiple kinds don't overlap.
func tick(delta: float, slot_index: int, slot_total: int, row_index: int) -> void:
	if not disabled:
		_cooldown_t = maxf(_cooldown_t - delta, 0.0)
	if is_instance_valid(_runner):
		var x_offset: float = (slot_index - (slot_total - 1) / 2.0) * 34.0
		var y_offset: float = -150.0 - row_index * 34.0
		var bob: float = sin(Time.get_ticks_msec() / 500.0 + slot_index * 1.7) * 5.0
		global_position = _runner.global_position + Vector2(x_offset, y_offset + bob)
	queue_redraw()

func _draw() -> void:
	var ratio: float = 1.0 - (_cooldown_t / full_cooldown)
	var color := Color(0.5, 0.5, 0.5) if disabled else (Color(0.3, 1.0, 0.5) if ratio >= 1.0 else Color(1.0, 0.8, 0.3))
	draw_arc(Vector2.ZERO, 20.0, -PI / 2.0, -PI / 2.0 + TAU * clampf(ratio, 0.0, 1.0), 32, color, 3.0)
