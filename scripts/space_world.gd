extends Node2D

## Secret Level 13 - Space World (.todo.md). A genuinely different movement
## paradigm from every other level/endless mode: SpaceRunner free-flies
## (follows the pointer, no lanes/jump) instead of the lane-locked ground
## runner main.gd/runner.gd/spawner.gd share. Deliberately its own scene/
## script rather than a retrofit of main.gd's lane-based loop - see the
## .todo.md write-up for the reasoning.
##
## Still wears the same shared Aura economy: reads/writes
## GameState.session_snapshot exactly like main.gd's _restore_session()/
## _snapshot_session() (same field names, so returning to a normal level
## afterward carries everything forward untouched), and cleared_levels/
## grindset_tokens through the same trimmed SaveSystem blob.
##
## Scope decision: ticks passive Generator idle income (the same shared
## economy investment keeps paying off here) but does NOT spawn Defenders/
## run Power-up timers/open the Shop - a focused, stripped-down mini-stage
## rather than porting every lane-specific system into a paradigm several
## of them (Aura Magnet's radius pull, 5-Lane Expansion, Runner Clones...)
## were never designed for. A future pass could grow this; not required by
## the current .todo.md scope.

const LEVEL_ID := "space_world"
const GRINDSET_RATE_BONUS := 0.05 # mirrors main.gd's own const of the same name
const COMBO_TIMEOUT := 1.2

var level_def: Dictionary = {}

var aura: float = 0.0
var total_collected: float = 0.0
var total_fails: float = 0.0
var combo: int = 0
var best_combo: int = 0
var owned: Dictionary = {} # Generators.LIST id -> count, idle income only - see header
var unlocked_achievements: Dictionary = {}
var _session: Dictionary = {} # full incoming snapshot - fields this scene doesn't touch pass through unchanged

var cleared_levels: Dictionary = {}
var grindset_tokens: int = 0

var _elapsed: float = 0.0
var level_active: bool = true
var _time_since_last_pickup: float = 0.0
var _distance_traveled: float = 0.0
var _last_runner_pos: Vector2 = Vector2.ZERO

var _shake_time: float = 0.0
var _shake_strength: float = 0.0

var world: Node2D
var camera: Camera2D
var level_background: LevelBackground
var runner: SpaceRunner # see space_runner.gd header for why this isn't named `ship`
var spawner: SpaceSpawner
var hud: Hud
var toasts: Toast
var slam: BigSlam
var result_card: LevelResultCard
var flash_layer: CanvasLayer
var flash_rect: ColorRect
var edge_rect: ColorRect
var _vp_size: Vector2 = Vector2.ZERO

func _ready() -> void:
	randomize()
	level_def = LevelDefs.get_def(LEVEL_ID)
	_vp_size = get_viewport().get_visible_rect().size
	_load_session()
	_build_scene()
	_connect_signals()
	Music.play_gameplay()

func _load_session() -> void:
	if GameState.has_session():
		_session = GameState.session_snapshot.duplicate(true)
	aura = _session.get("aura", 0.0)
	total_collected = _session.get("total_collected", 0.0)
	total_fails = _session.get("total_fails", 0.0)
	best_combo = int(_session.get("best_combo", 0))
	owned = _session.get("owned", {})
	unlocked_achievements = _session.get("unlocked_achievements", {})

	var save_data: Dictionary = SaveSystem.load_data()
	cleared_levels = save_data.get("cleared_levels", {})
	grindset_tokens = int(save_data.get("grindset_tokens", 0))

func _build_scene() -> void:
	world = Node2D.new()
	add_child(world)

	camera = Camera2D.new()
	camera.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	camera.position = Vector2.ZERO
	add_child(camera)
	camera.make_current()

	level_background = LevelBackground.new()
	world.add_child(level_background)
	level_background.setup(level_def.background_theme, _vp_size)
	level_background.run_speed = 70.0 # gentle constant drift - free-flight has no run_speed of its own to drive it

	runner = SpaceRunner.new()
	world.add_child(runner)
	runner.setup(_vp_size)
	_last_runner_pos = runner.position

	spawner = SpaceSpawner.new()
	world.add_child(spawner)
	spawner.setup(_vp_size, runner)

	hud = Hud.new()
	add_child(hud)
	hud.set_currency(level_def.resource_name, level_def.currency_icon)
	hud.set_music_attribution(MemeAudio.song_for_level(level_def.get("index", 13)))

	_build_menu_button()

	toasts = Toast.new()
	add_child(toasts)

	slam = BigSlam.new()
	add_child(slam)

	result_card = LevelResultCard.new()
	add_child(result_card)

	flash_layer = CanvasLayer.new()
	flash_layer.layer = 50
	add_child(flash_layer)

	flash_rect = ColorRect.new()
	flash_rect.color = Color(1, 1, 1, 0)
	flash_rect.size = _vp_size
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash_layer.add_child(flash_rect)

	edge_rect = ColorRect.new()
	edge_rect.size = _vp_size
	edge_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var edge_mat := ShaderMaterial.new()
	edge_mat.shader = load("res://assets/shaders/edge_vignette.gdshader")
	edge_rect.material = edge_mat
	flash_layer.add_child(edge_rect)

## Same non-modal CanvasLayer-overlay pattern main.gd._build_menu_button()
## uses - never a blocking popup, project hard rule.
func _build_menu_button() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)

	var btn := Button.new()
	btn.text = "MENU"
	btn.position = Vector2(_vp_size.x - 110.0, _vp_size.y - 64.0)
	btn.size = Vector2(90, 44)
	btn.add_theme_font_size_override("font_size", 16)
	btn.add_theme_color_override("font_color", Color(1, 1, 1))
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.85, 0.3, 0.3)
	style.set_corner_radius_all(10)
	btn.add_theme_stylebox_override("normal", style)
	btn.add_theme_stylebox_override("hover", style)
	btn.add_theme_stylebox_override("pressed", style)
	btn.pressed.connect(_on_menu_pressed)
	layer.add_child(btn)

func _connect_signals() -> void:
	spawner.pickup_collected.connect(_on_pickup_collected)
	spawner.junk_hit.connect(_on_junk_hit)
	result_card.continue_pressed.connect(_on_result_continue)

func _process(delta: float) -> void:
	if not level_active:
		return

	runner.set_target(get_viewport().get_mouse_position())
	_distance_traveled += runner.position.distance_to(_last_runner_pos)
	_last_runner_pos = runner.position

	_elapsed += delta
	spawner.run_progress = clampf(_elapsed / level_def.duration, 0.0, 1.0)

	var idle_rate: float = _total_rate()
	aura += idle_rate * delta

	_time_since_last_pickup += delta
	if _time_since_last_pickup > COMBO_TIMEOUT and combo > 0:
		combo = 0

	var burst_offset := Vector2.ZERO
	if _shake_time > 0.0:
		_shake_time -= delta
		burst_offset = Vector2(randf_range(-_shake_strength, _shake_strength), randf_range(-_shake_strength, _shake_strength))
	camera.offset = burst_offset

	Music.set_intensity(spawner.run_progress)

	hud.update_state(aura, combo, best_combo, int(_distance_traveled), int(total_fails), idle_rate)
	hud.update_level(level_def.name, level_def.resource_color, "%.0fs / %.0fs" % [_elapsed, level_def.duration], spawner.run_progress)
	_check_achievements()

	if _elapsed >= level_def.duration:
		_end_level(true)

func _total_rate() -> float:
	var rate: float = 0.0
	for i in range(Generators.LIST.size()):
		var def: Dictionary = Generators.LIST[i]
		var count: int = int(owned.get(def.id, 0))
		rate += count * def.rate
	rate *= (1.0 + float(grindset_tokens) * GRINDSET_RATE_BONUS)
	return rate

func _award_aura(amount: float, burst_pos: Vector2, burst_color: Color) -> void:
	aura += amount
	total_collected += amount
	combo += 1
	_time_since_last_pickup = 0.0
	if combo > best_combo:
		best_combo = combo
	SFX.play_pickup()
	spawn_burst(burst_pos, burst_color, 10)

func _on_pickup_collected(amount: float) -> void:
	_award_aura(amount, runner.global_position, Color(1.0, 0.85, 0.1))
	spawn_floating_text(Phrases.random_combo(), runner.global_position + Vector2(0, -70), Color(1, 0.9, 0.2))

func _on_junk_hit() -> void:
	total_fails += 1
	combo = 0
	FailFeedback.trigger(self)

func _check_achievements() -> void:
	var stats: Dictionary = {
		"total_collected": total_collected,
		"total_fails": total_fails,
		"generators_owned": 0,
		"best_combo": best_combo,
		"active_chaos_systems": 0,
	}
	for a in Achievements.LIST:
		if unlocked_achievements.get(a.id, false):
			continue
		if stats.get(a.check, 0.0) >= a.value:
			unlocked_achievements[a.id] = true
			SFX.play_achievement()
			spawn_toast("ACHIEVEMENT: " + a.desc, Color(0.6, 0.8, 1.0))

func _end_level(won: bool) -> void:
	if not level_active:
		return
	level_active = false
	Music.stop_gameplay()
	spawner.stop_and_clear()

	if won:
		if not cleared_levels.get(LEVEL_ID, false):
			cleared_levels[LEVEL_ID] = true
		var ach_id: String = level_def.get("achievement_id", "")
		if ach_id != "" and not unlocked_achievements.get(ach_id, false):
			unlocked_achievements[ach_id] = true
			SFX.play_achievement()
			spawn_toast("ACHIEVEMENT: " + Achievements.get_level_desc(ach_id), Color(0.6, 0.8, 1.0))
		screen_shake(30.0, 0.4)
		flash_screen(Color(level_def.resource_color, 0.4), 0.3)
		spawn_burst(runner.global_position, level_def.resource_color, 40)
		SFX.play_level_clear()
		result_card.show_result(true, level_def.name, level_def.get("badge_label", "CLEARED"), level_def.resource_color)
	else:
		screen_shake(22.0, 0.3)
		flash_screen(Color(1.0, 0.2, 0.2, 0.4), 0.3)
		SFX.play_level_fail()
		result_card.show_result(false, level_def.name, "TRY AGAIN", Color(1.0, 0.3, 0.3))

	SaveSystem.save({"cleared_levels": cleared_levels, "grindset_tokens": grindset_tokens})

func _on_result_continue() -> void:
	_snapshot_session()
	get_tree().change_scene_to_file("res://scenes/LevelSelect.tscn")

## Same shape as main.gd._snapshot_session() - fields this scene never
## touches (owned_defenders, magnet_tier, alpha_battery_owned, ...) are
## carried through from the incoming _session dict untouched, so returning
## to a normal level afterward loses nothing.
func _snapshot_session() -> void:
	_session["aura"] = aura
	_session["total_collected"] = total_collected
	_session["total_fails"] = total_fails
	_session["best_combo"] = best_combo
	_session["owned"] = owned
	_session["unlocked_achievements"] = unlocked_achievements
	GameState.save_session(_session)

## No snapshot, matching main.gd._on_menu_pressed() exactly - leaving to the
## title screen always wipes GameState.session_snapshot on arrival anyway
## (title_screen.gd._ready()), so there's nothing worth stashing first.
func _on_menu_pressed() -> void:
	SFX.play_ui_toggle()
	Music.stop_gameplay()
	get_tree().change_scene_to_file("res://scenes/TitleScreen.tscn")

func screen_shake(strength: float, duration: float) -> void:
	_shake_strength = strength
	_shake_time = duration

func flash_screen(color: Color, duration: float) -> void:
	flash_rect.color = color
	var tween := create_tween()
	tween.tween_property(flash_rect, "color:a", 0.0, duration)

func flash_edges(tint: Color, duration: float) -> void:
	var mat: ShaderMaterial = edge_rect.material
	mat.set_shader_parameter("tint", tint)
	mat.set_shader_parameter("intensity", 1.0)
	var tween := create_tween()
	tween.tween_property(mat, "shader_parameter/intensity", 0.0, duration)

func spawn_floating_text(text: String, world_pos: Vector2, color: Color) -> void:
	var ft := FloatingText.new()
	world.add_child(ft)
	ft.setup(text, world_pos, color)

func spawn_toast(text: String, color: Color) -> void:
	toasts.show_toast(text, color)

func spawn_slam(text: String, color: Color) -> void:
	slam.slam(text, color)

func spawn_burst(world_pos: Vector2, color: Color, amount: int) -> void:
	var particles := CPUParticles2D.new()
	world.add_child(particles)
	particles.position = world_pos
	particles.emitting = true
	particles.one_shot = true
	particles.amount = amount
	particles.lifetime = 0.5
	particles.explosiveness = 1.0
	particles.direction = Vector2.UP
	particles.spread = 180.0
	particles.gravity = Vector2(0, 500)
	particles.initial_velocity_min = 80.0
	particles.initial_velocity_max = 220.0
	particles.scale_amount_min = 3.0
	particles.scale_amount_max = 6.0
	particles.color = color
	get_tree().create_timer(0.6).timeout.connect(particles.queue_free)
