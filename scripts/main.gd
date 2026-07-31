extends Node2D

## Top-level game state and wiring. Everything (runner, spawner, HUD, shop,
## toasts) is built procedurally here rather than laid out in the editor -
## visuals are hand-authored SVGs loaded from assets/sprites/ (see individual
## entity scripts), swap any file there for new art without touching logic.
##
## Hard rule for this project: never call get_tree().paused = true, and never
## add a pause/escape input action. Every overlay is a CanvasLayer drawn on
## top of the still-running game, never a blocking modal.

const RUN_SPEED_START := 520.0
const RUN_SPEED_MAX := 1300.0
const RUN_SPEED_RAMP := 16.0 # px/s^2, single knob for "how hard is this"
const COMBO_TIMEOUT := 1.2
const COMBO_MILESTONE_STEP := 5
const AUTOSAVE_INTERVAL := 10.0
const TAP_BONUS := 0.4 # tapping/clicking the runner directly - the "cookie clicker" half
const AURA_GAIN_PAUSE := 2.0 # seconds idle-rate accrual freezes after an obstacle hit
const ALPHA_LIFE_DURATION := 7.0
const ALPHA_METER_PER_AWARD := 0.06 # ~17 pickups/taps to charge the meter
const ALPHA_SPEED_MULT := 1.6

var aura: float = 0.0
var total_collected: float = 0.0
var total_fails: float = 0.0
var combo: int = 0
var best_combo: int = 0
var distance: float = 0.0
var run_speed: float = RUN_SPEED_START
var owned: Dictionary = {} # generator id (String) -> count (int)
var unlocked_achievements: Dictionary = {} # achievement id (String) -> true

var is_alpha_life: bool = false
var alpha_meter: float = 0.0
var _alpha_life_t: float = 0.0
var _base_run_speed: float = RUN_SPEED_START

var _time_since_last_pickup: float = 0.0
var _shake_time: float = 0.0
var _shake_strength: float = 0.0
var _aura_gain_paused_t: float = 0.0

var camera: Camera2D
var world: Node2D
var lane_track: LaneTrack
var runner: Runner
var spawner: Spawner
var hud: Hud
var shop: ShopOverlay
var toasts: Toast
var slam: BigSlam
var flash_layer: CanvasLayer
var flash_rect: ColorRect
var edge_rect: ColorRect
var alpha_layer: CanvasLayer
var alpha_border_rect: ColorRect

func _ready() -> void:
	randomize()
	_build_scene()
	_load()
	_connect_signals()
	_start_autosave()

func _build_scene() -> void:
	var vp_size: Vector2 = get_viewport().get_visible_rect().size

	world = Node2D.new()
	add_child(world)

	camera = Camera2D.new()
	# FIXED_TOP_LEFT keeps world (0,0) mapped to screen top-left, matching
	# the plain viewport-pixel coordinates used for lanes/spawn/hit_y below.
	camera.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	camera.position = Vector2.ZERO
	add_child(camera)
	camera.make_current()

	var center_x: float = vp_size.x / 2.0
	var lane_xs: Array = [center_x - 180.0, center_x, center_x + 180.0]
	var base_y: float = vp_size.y - 160.0

	lane_track = LaneTrack.new()
	world.add_child(lane_track)
	lane_track.setup(lane_xs, vp_size)

	alpha_layer = CanvasLayer.new()
	alpha_layer.layer = 5 # above gameplay (world is layer 0), below hud (layer 10)
	add_child(alpha_layer)

	alpha_border_rect = ColorRect.new()
	alpha_border_rect.size = vp_size
	alpha_border_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var alpha_mat := ShaderMaterial.new()
	alpha_mat.shader = load("res://assets/shaders/alpha_border.gdshader")
	alpha_border_rect.material = alpha_mat
	alpha_layer.add_child(alpha_border_rect)

	runner = Runner.new()
	world.add_child(runner)
	runner.setup(lane_xs, base_y)

	spawner = Spawner.new()
	world.add_child(spawner)
	spawner.setup(lane_xs, base_y, runner)

	hud = Hud.new()
	add_child(hud)

	shop = ShopOverlay.new()
	shop.main = self
	add_child(shop)

	toasts = Toast.new()
	add_child(toasts)

	slam = BigSlam.new()
	add_child(slam)

	flash_layer = CanvasLayer.new()
	flash_layer.layer = 50
	add_child(flash_layer)

	flash_rect = ColorRect.new()
	flash_rect.color = Color(1, 1, 1, 0)
	flash_rect.size = vp_size
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash_layer.add_child(flash_rect)

	edge_rect = ColorRect.new()
	edge_rect.size = vp_size
	edge_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var edge_mat := ShaderMaterial.new()
	edge_mat.shader = load("res://assets/shaders/edge_vignette.gdshader")
	edge_rect.material = edge_mat
	flash_layer.add_child(edge_rect)

func _connect_signals() -> void:
	spawner.pickup_collected.connect(_on_pickup_collected)
	spawner.obstacle_hit.connect(_on_obstacle_hit)
	runner.tapped.connect(_on_runner_tapped)

func _process(delta: float) -> void:
	_base_run_speed = clampf(_base_run_speed + RUN_SPEED_RAMP * delta, RUN_SPEED_START, RUN_SPEED_MAX)
	run_speed = _base_run_speed * (ALPHA_SPEED_MULT if is_alpha_life else 1.0)
	distance += run_speed * delta
	spawner.run_speed = run_speed
	lane_track.run_speed = run_speed
	runner.run_speed = run_speed

	if is_alpha_life:
		_alpha_life_t -= delta
		if _alpha_life_t <= 0.0:
			_deactivate_alpha_life()

	var idle_rate: float = _total_rate()
	if _aura_gain_paused_t > 0.0:
		_aura_gain_paused_t = maxf(0.0, _aura_gain_paused_t - delta)
	else:
		aura += idle_rate * delta

	_time_since_last_pickup += delta
	if _time_since_last_pickup > COMBO_TIMEOUT and combo > 0:
		combo = 0

	var burst_offset := Vector2.ZERO
	if _shake_time > 0.0:
		_shake_time -= delta
		burst_offset = Vector2(randf_range(-_shake_strength, _shake_strength), randf_range(-_shake_strength, _shake_strength))

	# Constant micro-shake that scales with run_speed itself (not just fail/
	# milestone bursts) so higher speed always feels a little more unstable.
	var speed_intensity: float = clampf((run_speed - RUN_SPEED_START) / (RUN_SPEED_MAX - RUN_SPEED_START), 0.0, 1.0)
	var micro_strength: float = speed_intensity * 2.5
	var micro_offset := Vector2(randf_range(-micro_strength, micro_strength), randf_range(-micro_strength, micro_strength))
	camera.offset = burst_offset + micro_offset

	var alpha_mat: ShaderMaterial = alpha_border_rect.material
	alpha_mat.set_shader_parameter("intensity", 1.0 if is_alpha_life else 0.0)

	hud.update_state(aura, combo, best_combo, int(distance), int(total_fails), idle_rate, _aura_gain_paused_t > 0.0)
	hud.update_alpha(alpha_meter, is_alpha_life, maxf(_alpha_life_t, 0.0), ALPHA_LIFE_DURATION)
	_check_achievements()

func _total_rate() -> float:
	var rate: float = 0.0
	for i in range(Generators.LIST.size()):
		var def: Dictionary = Generators.LIST[i]
		var count: int = int(owned.get(def.id, 0))
		rate += count * def.rate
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

	if not is_alpha_life:
		alpha_meter = clampf(alpha_meter + ALPHA_METER_PER_AWARD, 0.0, 1.0)
		if alpha_meter >= 1.0:
			_activate_alpha_life()

	if combo > 0 and combo % COMBO_MILESTONE_STEP == 0:
		# Escalates with combo tier so the feedback keeps building instead of
		# repeating flat - tier 1 is a small pop, tier 6+ is chaos.
		var tier: int = combo / COMBO_MILESTONE_STEP
		screen_shake(minf(8.0 + tier * 3.0, 32.0), 0.2)
		flash_screen(Color(1, 1, 0.4, minf(0.25 + tier * 0.05, 0.6)), 0.15)
		spawn_slam(Phrases.random_combo(), Color(1.0, 0.85, 0.1))
		SFX.play_combo_milestone()
	elif combo > 0 and combo % 3 == 0:
		# Smaller, more frequent micro-popup between the big milestones -
		# keeps the screen busy without escalating to full slam treatment.
		spawn_toast("%d IN A ROW" % combo, Color(0.6, 1.0, 0.75))

func _on_pickup_collected(amount: float) -> void:
	_award_aura(amount, runner.global_position, Color(1.0, 0.85, 0.1))
	spawn_floating_text(Phrases.random_combo(), runner.global_position + Vector2(0, -100), Color(1, 0.9, 0.2))

func _on_runner_tapped(screen_pos: Vector2) -> void:
	# The literal "cookie clicker" action - tap/click the runner directly for
	# a small bonus, on top of (not instead of) lane pickups. Shares the same
	# combo/milestone escalation so rapid tapping between dodges is a real
	# second input loop layered onto the runner, not a separate menu.
	_award_aura(TAP_BONUS, screen_pos, Color(1.0, 0.65, 0.95))
	spawn_floating_text("+TAP", screen_pos + Vector2(0, -30), Color(1.0, 0.65, 0.95))

func _on_obstacle_hit() -> void:
	if is_alpha_life:
		# Phased through - Alpha Life takes no fail penalty at all, just a
		# small "nothing can touch me" sting instead of the usual buzzer.
		spawn_burst(runner.global_position, Color(1.0, 0.85, 0.2), 14)
		SFX.play_pickup()
		return
	total_fails += 1
	combo = 0
	_aura_gain_paused_t = AURA_GAIN_PAUSE
	FailFeedback.trigger(self)

func _activate_alpha_life() -> void:
	is_alpha_life = true
	_alpha_life_t = ALPHA_LIFE_DURATION
	alpha_meter = 0.0
	runner.set_alpha(true)
	SFX.play_alpha_activate()
	SFX.play_alpha_loop()
	screen_shake(14.0, 0.25)
	flash_screen(Color(1.0, 0.85, 0.2, 0.35), 0.25)
	spawn_slam("ALPHA LIFE", Color(1.0, 0.85, 0.2))

func _deactivate_alpha_life() -> void:
	is_alpha_life = false
	_alpha_life_t = 0.0
	runner.set_alpha(false)
	SFX.stop_alpha_loop()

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

func can_afford(index: int) -> bool:
	var def: Dictionary = Generators.LIST[index]
	var count: int = int(owned.get(def.id, 0))
	return aura >= Generators.cost_for(index, count)

func buy_generator(index: int) -> void:
	var def: Dictionary = Generators.LIST[index]
	var count: int = int(owned.get(def.id, 0))
	var cost: float = Generators.cost_for(index, count)
	if aura < cost:
		return
	aura -= cost
	owned[def.id] = count + 1
	shop.refresh()
	SFX.play_buy()
	spawn_toast(def.name + " HIRED", Color(0.4, 1.0, 0.5))

func _check_achievements() -> void:
	var owned_total: int = 0
	for key in owned.keys():
		owned_total += int(owned[key])

	var stats: Dictionary = {
		"total_collected": total_collected,
		"total_fails": total_fails,
		"generators_owned": owned_total,
		"best_combo": best_combo,
	}

	for a in Achievements.LIST:
		if unlocked_achievements.get(a.id, false):
			continue
		if stats.get(a.check, 0.0) >= a.value:
			unlocked_achievements[a.id] = true
			SFX.play_achievement()
			spawn_toast("ACHIEVEMENT: " + a.desc, Color(0.6, 0.8, 1.0))

func _start_autosave() -> void:
	var timer := Timer.new()
	timer.wait_time = AUTOSAVE_INTERVAL
	add_child(timer)
	timer.timeout.connect(_save)
	timer.start()

func _save() -> void:
	SaveSystem.save({
		"aura": aura,
		"total_collected": total_collected,
		"total_fails": total_fails,
		"best_combo": best_combo,
		"owned": owned,
		"unlocked_achievements": unlocked_achievements,
	})

func _load() -> void:
	var data: Dictionary = SaveSystem.load_data()
	if data.is_empty():
		return
	aura = data.get("aura", 0.0)
	total_collected = data.get("total_collected", 0.0)
	total_fails = data.get("total_fails", 0.0)
	best_combo = int(data.get("best_combo", 0))
	owned = data.get("owned", {})
	unlocked_achievements = data.get("unlocked_achievements", {})
	shop.refresh()
