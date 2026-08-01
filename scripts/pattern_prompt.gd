class_name PatternPrompt
extends CanvasLayer

## Level 9 (Griddy Pattern Gauntlet) - a persistent, obvious readout for the
## Simon-Says sequence + reaction window, replacing the old approach (a
## BigSlam text callout built from PATTERN_ICONS glyphs, which faded out in
## under a second while the player still had ~4s left to react). Shows the
## real sequence as arrow-icon slots (dims/highlights/checks off as each
## input lands) plus a big numeric countdown and a shrinking timer bar, both
## driven every frame from main.gd's own _pattern_window_t.

const SLOT_SIZE := 56.0
const SLOT_GAP := 14.0
const ACTION_ICON := {
	"left": "res://assets/sprites/icon_arrow_left.png",
	"right": "res://assets/sprites/icon_arrow_right.png",
	"jump": "res://assets/sprites/icon_arrow_up.png",
}

var _vp_size: Vector2
var _row: Control
var _countdown_label: Label
var _bar_bg: ColorRect
var _bar_fill: ColorRect
var _slot_styles: Array = [] # StyleBoxFlat per slot, mutated in place for state color
var _slot_icons: Array = [] # TextureRect per slot
var _current_index: int = -1
var _last_whole: int = -1

func _ready() -> void:
	layer = 45 # above gameplay/HUD(10), below flash_layer(50)/BigSlam(55)
	visible = false
	_vp_size = get_viewport().get_visible_rect().size

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var row_y: float = _vp_size.y * 0.30

	_countdown_label = Label.new()
	_countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_countdown_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_countdown_label.add_theme_font_size_override("font_size", 40)
	_countdown_label.add_theme_color_override("font_color", Color(1, 1, 1))
	_countdown_label.position = Vector2(_vp_size.x / 2.0 - 110.0, row_y - 66.0)
	_countdown_label.size = Vector2(220.0, 52.0)
	_countdown_label.pivot_offset = Vector2(110.0, 26.0)
	_countdown_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_countdown_label)

	_row = Control.new()
	_row.position = Vector2(0, row_y)
	_row.size = Vector2(_vp_size.x, SLOT_SIZE)
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_row)

	_bar_bg = ColorRect.new()
	_bar_bg.color = Color(1, 1, 1, 0.15)
	_bar_bg.position = Vector2(0, row_y + SLOT_SIZE + 12.0)
	_bar_bg.size = Vector2(0, 8)
	_bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_bar_bg)

	_bar_fill = ColorRect.new()
	_bar_fill.color = Color(0.95, 0.3, 0.75)
	_bar_fill.position = _bar_bg.position
	_bar_fill.size = Vector2(0, 8)
	_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_bar_fill)

func _process(_delta: float) -> void:
	if not visible or _current_index < 0 or _current_index >= _slot_icons.size():
		return
	# Same pulse idiom hud.gd uses for the ALPHA LIFE label - the "act now"
	# slot breathes so it reads as the one needing input right now.
	var pulse: float = 1.0 + sin(Time.get_ticks_msec() / 120.0) * 0.14
	_slot_icons[_current_index].scale = Vector2(pulse, pulse)

## Builds a fresh row of slots for `sequence` (Array of "left"/"right"/"jump")
## and shows the whole prompt - called once per pattern from main.gd's
## _start_pattern().
func show_pattern(sequence: Array, window: float) -> void:
	visible = true
	_last_whole = -1
	_countdown_label.add_theme_color_override("font_color", Color(1, 1, 1))

	for child in _row.get_children():
		child.queue_free()
	_slot_styles.clear()
	_slot_icons.clear()

	var count: int = sequence.size()
	var total_w: float = count * SLOT_SIZE + maxi(count - 1, 0) * SLOT_GAP
	var start_x: float = (_vp_size.x - total_w) / 2.0

	for i in range(count):
		var action: String = sequence[i]
		var box := Panel.new()
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(12)
		box.add_theme_stylebox_override("panel", style)
		box.position = Vector2(start_x + i * (SLOT_SIZE + SLOT_GAP), 0)
		box.size = Vector2(SLOT_SIZE, SLOT_SIZE)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_row.add_child(box)

		var icon := TextureRect.new()
		icon.texture = load(ACTION_ICON[action])
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.position = Vector2.ZERO
		icon.size = Vector2(SLOT_SIZE, SLOT_SIZE)
		icon.pivot_offset = Vector2(SLOT_SIZE / 2.0, SLOT_SIZE / 2.0)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(icon)

		_slot_styles.append(style)
		_slot_icons.append(icon)

	_bar_bg.position.x = start_x
	_bar_bg.size.x = total_w
	_bar_fill.position.x = start_x
	_bar_fill.size = Vector2(total_w, _bar_fill.size.y)

	mark_progress(0)
	update_timer(window, window)

## current_index = how many actions have been correctly entered so far -
## everything before it reads as done (green, checked off), that slot itself
## as "do this now" (pink, pulsing), everything after as dim/pending.
func mark_progress(current_index: int) -> void:
	_current_index = current_index
	for i in range(_slot_styles.size()):
		var style: StyleBoxFlat = _slot_styles[i]
		var icon: TextureRect = _slot_icons[i]
		if i < current_index:
			style.bg_color = Color(0.3, 0.9, 0.5, 0.4)
			icon.modulate = Color(1, 1, 1, 0.7)
			icon.scale = Vector2(0.85, 0.85)
		elif i == current_index:
			style.bg_color = Color(0.95, 0.3, 0.75, 0.55)
			icon.modulate = Color(1, 1, 1, 1)
			icon.scale = Vector2(1.0, 1.0)
		else:
			style.bg_color = Color(1, 1, 1, 0.12)
			icon.modulate = Color(1, 1, 1, 0.5)
			icon.scale = Vector2(1.0, 1.0)

## Called every frame the pattern is active (main.gd's _update_pattern_tracking)
## - drives both the big number and the shrinking bar off the same
## remaining/window ratio, so they never drift out of sync with each other.
func update_timer(remaining: float, window: float) -> void:
	var whole: int = int(ceil(maxf(remaining, 0.0)))
	if whole != _last_whole:
		_last_whole = whole
		_countdown_label.text = str(whole)
		_punch(_countdown_label)
		if whole <= 1:
			_countdown_label.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3))
	var ratio: float = clampf(remaining / window, 0.0, 1.0) if window > 0.0 else 0.0
	_bar_fill.size.x = _bar_bg.size.x * ratio
	_bar_fill.color = Color(0.95, 0.3, 0.75).lerp(Color(1.0, 0.2, 0.2), 1.0 - ratio)

## Success/fail flash, then hides - called from main.gd's _end_pattern().
func resolve(success: bool) -> void:
	_countdown_label.text = "NICE!" if success else "MISS"
	_countdown_label.add_theme_color_override("font_color", Color(0.3, 0.9, 0.5) if success else Color(1.0, 0.25, 0.25))
	_punch(_countdown_label)
	var t := get_tree().create_timer(0.35)
	t.timeout.connect(hide_prompt)

func hide_prompt() -> void:
	visible = false
	_current_index = -1

func _punch(label: Label) -> void:
	label.scale = Vector2(1.5, 1.5)
	var tween := create_tween()
	tween.tween_property(label, "scale", Vector2(1.0, 1.0), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
