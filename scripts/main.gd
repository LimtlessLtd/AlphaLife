extends Node2D

## Top-level game state and wiring. Everything (runner, spawner, HUD, shop,
## toasts) is built procedurally here rather than laid out in the editor -
## visuals are procedurally-shaded PNGs loaded from assets/sprites/ (see individual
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

# "Sigma Grindset Reset" (.todo.md Core UX's resolved note / Fresh Ideas'
# Prestige-Rebirth loop) - the one deliberate exception alongside
# cleared_levels: Grindset Tokens survive a full relaunch in the same
# trimmed save blob (_save()/_load() below), unlike aura/owned/etc, which
# reset to zero every session.
const GRINDSET_TOKENS_PER := 200000.0 # total_collected needed per token
const GRINDSET_RATE_BONUS := 0.05 # +5% idle rate per token, permanent
var grindset_tokens: int = 0

var is_alpha_life: bool = false
var alpha_meter: float = 0.0
var _alpha_life_t: float = 0.0
var _base_run_speed: float = RUN_SPEED_START

# Shop Rework (.todo.md) - Defenders: two purchase axes per Defenders.LIST
# entry (id -> count owned / id -> current tier, 0 = not yet owned), plus the
# actual on-screen companion nodes those purchases spawn.
var owned_defenders: Dictionary = {} # defender id (String) -> count (int)
var defender_tier: Dictionary = {} # defender id (String) -> tier (int)
var _defender_companions: Dictionary = {} # defender id (String) -> Array[DefenderCompanion]

# Shop Rework - Aura Power-ups.
var magnet_tier: int = 0
var combo_shield_owned: bool = false
var _combo_shield_ready: bool = true
var _combo_shield_cd_t: float = 0.0
var _overclock_t: float = 0.0
var _golden_touch_t: float = 0.0
var _was_overclock: bool = false
var _goy_boost_t: float = 0.0 # Falling Drops "good" reward - temp +1 NPC Goy tier

# Level Mode (see .todo.md "NEXT PROJECT: Level Mode"). level_id == "" is
# endless mode - every branch below is gated on that so endless play is
# byte-for-byte the same as before Level Mode existed.
var level_id: String = ""
var level_def: Dictionary = {}
var level_active: bool = true
var level_elapsed: float = 0.0
var level_resource: float = 0.0 # this level's own themed currency, paid into
	# real `aura` on _end_level() - "shared Aura economy stays as the
	# meta-currency levels pay into afterward" per the design doc.
var level_counter: float = 0.0 # generic goal-progress counter (rizz checks,
	# golems popped, patterns hit, real pickups told apart from decoys...)
var level_fails: int = 0
var level_pickups_spawned: int = 0
var level_pickups_collected: int = 0
var cleared_levels: Dictionary = {} # level id -> true

# Level 5 (Sigma Grindset Gauntlet) fixed-budget state.
var level_budget: float = 0.0
var _grindset_spike_t: float = 0.0
const GRINDSET_SPIKE_COST := 15.0
const GRINDSET_SPIKE_HARD := 90.0
const GRINDSET_SPIKE_SOFT := 30.0

# Level 6 (Fanum Tax Heist) thief NPC state.
var _thief_t: float = 0.0

# Level 9 (Griddy Pattern Gauntlet) Simon-Says state. Watches Runner's public
# lane/is_jumping/is_sliding for edges rather than adding pattern-awareness
# to runner.gd itself, so Runner stays a dumb, reusable input surface.
const PATTERN_ICONS := {"left": "<", "right": ">", "jump": "^", "slide": "v"}
const PATTERN_WINDOW := 4.0
const PATTERN_GAP := 4.0
var _pattern_active: bool = false
var _pattern_next_t: float = 0.0
var _pattern_window_t: float = 0.0
var _pattern_sequence: Array = []
var _pattern_index: int = 0
var _prev_lane: int = 1
var _prev_jumping: bool = false
var _prev_sliding: bool = false

# Level 10 (Glitch NPC Override) control-remap state.
var _glitch_active: bool = false
var _glitch_t: float = 0.0

var level_background: LevelBackground
var result_card: LevelResultCard
var active_boss: BossEntity = null
var _boss_intermission_t: float = 0.0

# Level 3 (Rizz or Get Ratio'd) tap-window state.
var _rizz_active: bool = false
var _rizz_next_t: float = 0.0
var _rizz_window_t: float = 0.0
var _rizz_taps_done: int = 0
var _rizz_target_taps: int = 0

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
	level_id = GameState.pending_level_id
	GameState.pending_level_id = ""
	level_def = LevelDefs.get_def(level_id) if level_id != "" else {}
	_build_scene()
	_load()
	_connect_signals()
	_start_autosave()
	Music.play_gameplay(_music_variant_for_level())
	if level_id != "":
		_start_level()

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

	if level_id != "":
		level_background = LevelBackground.new()
		world.add_child(level_background)
		level_background.setup(level_def.background_theme, vp_size)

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
	spawner.setup(lane_xs, base_y, runner, level_def)

	hud = Hud.new()
	add_child(hud)

	shop = ShopOverlay.new()
	shop.main = self
	add_child(shop)

	_build_menu_button()

	toasts = Toast.new()
	add_child(toasts)

	slam = BigSlam.new()
	add_child(slam)

	if level_id != "":
		result_card = LevelResultCard.new()
		add_child(result_card)
		result_card.continue_pressed.connect(_on_result_continue)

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

## "MENU" button (.todo.md Core UX) - the only way back to TitleScreen.tscn
## mid-run before this existed was quitting the app outright. Same non-modal
## CanvasLayer-overlay-on-top-of-the-still-running-game pattern ShopOverlay's
## SHOP toggle already uses; no "are you sure?" confirmation needed since
## leaving a run costs nothing (session-only progress, see _save()/_load()).
func _build_menu_button() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)

	var btn := Button.new()
	btn.text = "MENU"
	btn.position = Vector2(130, 130)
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

## Music/SFX loop players are parented to the SceneTree root and survive
## scene changes on their own (see music.gd's header) - every scene-change
## call site has to explicitly stop whichever ones it started, same as
## _end_level() already does, or they'd keep playing forever under the title
## screen.
func _on_menu_pressed() -> void:
	SFX.play_ui_toggle()
	Music.stop_gameplay()
	if is_alpha_life:
		SFX.stop_alpha_loop()
	if _overclock_t > 0.0:
		SFX.stop_overclock_loop()
	get_tree().change_scene_to_file("res://scenes/TitleScreen.tscn")

func _connect_signals() -> void:
	spawner.pickup_collected.connect(_on_pickup_collected)
	spawner.pickup_spawned.connect(_on_pickup_spawned)
	spawner.obstacle_hit.connect(_on_obstacle_hit)
	spawner.missile_intercepted.connect(_on_missile_intercepted)
	spawner.missile_missed.connect(_on_missile_missed)
	spawner.chaos_burst_started.connect(_on_chaos_burst_started)
	spawner.pickup_stolen.connect(_on_pickup_stolen)
	spawner.drop_collected.connect(_on_drop_collected)
	spawner.drop_landed.connect(_on_drop_landed)
	runner.tapped.connect(_on_runner_tapped)

func _process(delta: float) -> void:
	if level_id != "" and not level_active:
		return # level over - freeze the world so the result card reads clearly

	if level_id != "" and level_def.has("slow_duration"):
		# Level 7: deliberately gentle ramp for the first slow_duration
		# seconds (starts below RUN_SPEED_START on purpose), then the ramp
		# multiplies hard for the final sprint_duration seconds.
		if level_elapsed < level_def.slow_duration:
			_base_run_speed = clampf(_base_run_speed + RUN_SPEED_RAMP * 0.15 * delta, RUN_SPEED_START * 0.55, RUN_SPEED_MAX)
		else:
			_base_run_speed = clampf(_base_run_speed + RUN_SPEED_RAMP * 6.0 * delta, RUN_SPEED_START * 0.55, RUN_SPEED_MAX)
	else:
		# Level 11: no new mechanic, just a much harder ramp_mult via
		# level_def (pure top-end difficulty/bragging rights per the design
		# doc) - defaults to 1.0 everywhere else, including endless mode.
		var ramp_mult: float = level_def.get("ramp_mult", 1.0) if level_id != "" else 1.0
		_base_run_speed = clampf(_base_run_speed + RUN_SPEED_RAMP * ramp_mult * delta, RUN_SPEED_START, RUN_SPEED_MAX)
	run_speed = _base_run_speed * (ALPHA_SPEED_MULT if is_alpha_life else 1.0)
	distance += run_speed * delta
	spawner.run_speed = run_speed
	lane_track.run_speed = run_speed
	runner.run_speed = run_speed
	if level_background:
		level_background.run_speed = run_speed
	spawner.golden_touch_active = _golden_touch_t > 0.0

	if is_alpha_life:
		_alpha_life_t -= delta
		if _alpha_life_t <= 0.0:
			_deactivate_alpha_life()

	var idle_rate: float = _total_rate()
	if _overclock_t > 0.0:
		idle_rate *= 2.0
	if level_id != "" and level_def.has("start_budget"):
		# Level 5: no passive income at all - the only income is the fixed
		# starting budget plus whatever's collected on-track.
		idle_rate = 0.0
	if _aura_gain_paused_t > 0.0:
		_aura_gain_paused_t = maxf(0.0, _aura_gain_paused_t - delta)
	else:
		aura += idle_rate * delta

	_update_power_ups(delta)
	_update_defenders(delta)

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
	spawner.run_progress = speed_intensity
	var micro_strength: float = speed_intensity * 2.5
	var micro_offset := Vector2(randf_range(-micro_strength, micro_strength), randf_range(-micro_strength, micro_strength))
	camera.offset = burst_offset + micro_offset

	# Boss-fight musical intensity (.todo.md Audio polish round 3) - reads as
	# musically bigger while a boss is up. Alpha Life deliberately does NOT
	# route through this anymore - see Music.set_drop()'s doc comment for why.
	Music.set_intensity(1.0 if active_boss != null else speed_intensity)

	var alpha_mat: ShaderMaterial = alpha_border_rect.material
	alpha_mat.set_shader_parameter("intensity", 1.0 if is_alpha_life else 0.0)

	hud.update_state(aura, combo, best_combo, int(distance), int(total_fails), idle_rate, _aura_gain_paused_t > 0.0)
	hud.update_alpha(alpha_meter, is_alpha_life, maxf(_alpha_life_t, 0.0), ALPHA_LIFE_DURATION)
	_check_achievements()

	if level_id != "":
		level_elapsed += delta
		var resource_display: float = level_budget if level_def.has("start_budget") else level_resource
		hud.update_level(level_def.name, level_def.resource_name, resource_display, level_def.resource_color, _level_goal_text())
		_check_level_progress()

		if level_active and level_def.has("ramp_spike_interval"):
			_grindset_spike_t += delta
			if _grindset_spike_t >= level_def.ramp_spike_interval:
				_grindset_spike_t = 0.0
				_trigger_ramp_spike()

		if level_def.has("slow_duration") and level_background:
			var sprint_t: float = clampf((level_elapsed - level_def.slow_duration) / level_def.sprint_duration, 0.0, 1.0)
			level_background.set_saturation(sprint_t)

		if level_active and level_def.has("thief_interval") and spawner.stolen_lane == -1:
			_thief_t += delta
			if _thief_t >= level_def.thief_interval:
				_thief_t = 0.0
				_spawn_thief()

		if level_active and level_def.has("pattern_len_min"):
			_update_pattern_tracking(delta)

		if level_active and level_def.has("glitch_interval"):
			_glitch_t -= delta
			if _glitch_t <= 0.0:
				if _glitch_active:
					_end_glitch()
				else:
					_start_glitch()

		if level_active and level_def.goal_type == "boss":
			if active_boss == null:
				_boss_intermission_t += delta
				var wait: float = 2.0 if level_counter == 0 else level_def.get("boss_interval", 15.0)
				if _boss_intermission_t >= wait:
					_boss_intermission_t = 0.0
					_spawn_boss()
			hud.update_boss(active_boss != null, active_boss.hp if active_boss else 0.0, active_boss.max_hp if active_boss else 0.0)

		if level_active and level_def.has("rizz_taps"):
			if _rizz_active:
				_rizz_window_t -= delta
				if _rizz_window_t <= 0.0:
					_end_rizz_check(false)
			else:
				_rizz_next_t -= delta
				if _rizz_next_t <= 0.0:
					_start_rizz_check()

## Shop Rework (.todo.md) power-up upkeep: consumable timers, Aura Magnet
## radius/ring, Combo Shield recharge, and pushing all of it out to the
## visual-only nodes (runner/hud/spawner) that actually render it.
func _update_power_ups(delta: float) -> void:
	if _overclock_t > 0.0:
		_overclock_t = maxf(0.0, _overclock_t - delta)
	if _golden_touch_t > 0.0:
		_golden_touch_t = maxf(0.0, _golden_touch_t - delta)
	if _goy_boost_t > 0.0:
		_goy_boost_t = maxf(0.0, _goy_boost_t - delta)

	var is_overclock_now: bool = _overclock_t > 0.0
	if is_overclock_now and not _was_overclock:
		SFX.play_overclock_loop()
	elif not is_overclock_now and _was_overclock:
		SFX.stop_overclock_loop()
	_was_overclock = is_overclock_now
	runner.set_overclock(is_overclock_now)
	hud.set_overclock(is_overclock_now)

	if combo_shield_owned and not _combo_shield_ready:
		_combo_shield_cd_t -= delta
		if _combo_shield_cd_t <= 0.0:
			_combo_shield_ready = true
			_combo_shield_cd_t = 0.0
			spawn_toast("SHIELD RECHARGED", Color(0.3, 0.9, 1.0))
	var shield_cd_ratio: float = 1.0 - clampf(_combo_shield_cd_t / PowerUps.COMBO_SHIELD.cooldown, 0.0, 1.0)
	runner.set_shield_state(combo_shield_owned, _combo_shield_ready, shield_cd_ratio)

	var magnet_r: float = PowerUps.AURA_MAGNET.tiers[magnet_tier - 1].radius if magnet_tier > 0 else 0.0
	spawner.magnet_radius = magnet_r
	runner.set_magnet_radius(magnet_r)

## Ticks every owned Defender companion's cooldown/position and actively
## spends "projectile"-trigger companions (NPC Goy) the moment they're ready
## and a target exists - "obstacle"-trigger companions (NPC Bodyguard) are
## spent reactively from _on_obstacle_hit() instead, see _try_consume_obstacle_defense().
func _update_defenders(delta: float) -> void:
	for i in range(Defenders.LIST.size()):
		var def: Dictionary = Defenders.LIST[i]
		var arr: Array = _defender_companions.get(def.id, [])
		var total: int = arr.size()
		for slot in range(total):
			var companion: DefenderCompanion = arr[slot]
			if not is_instance_valid(companion):
				continue
			companion.tick(delta, slot, total, i)
			if def.id == "npc_goy":
				# Falling Drops "good" reward - a temp +1 tier expressed as an
				# explicit override cooldown (see DefenderCompanion.set_boost).
				var boosted_tier: int = clampi(int(defender_tier.get(def.id, 0)) + 1, 1, def.tiers.size())
				companion.set_boost(_goy_boost_t > 0.0, Defenders.cooldown_for(i, boosted_tier))
			if companion.trigger == "projectile" and companion.is_ready():
				if spawner.auto_intercept_one():
					companion.consume()
					SFX.play_goy_pew()
					spawn_burst(companion.global_position, Color(0.3, 0.9, 1.0), 12)

## First ready companion whose Defender matches `trigger` ("obstacle" for
## NPC Bodyguard right now) - null if nothing's off cooldown.
func _find_ready_companion(trigger: String) -> DefenderCompanion:
	for i in range(Defenders.LIST.size()):
		var def: Dictionary = Defenders.LIST[i]
		if def.trigger != trigger:
			continue
		for companion in _defender_companions.get(def.id, []):
			if is_instance_valid(companion) and companion.is_ready():
				return companion
	return null

## Called from _on_obstacle_hit() before the normal fail penalty - tries an
## NPC Bodyguard companion first (renewable, meant to be the everyday
## defense), then the one-time Combo Shield as a backup. Returns true if the
## hit was fully negated.
func _try_consume_obstacle_defense() -> bool:
	var bodyguard: DefenderCompanion = _find_ready_companion("obstacle")
	if bodyguard != null:
		bodyguard.consume()
		SFX.play_shield_pop()
		spawn_burst(runner.global_position, Color(0.72, 0.31, 1.0), 14)
		spawn_floating_text("BLOCKED", runner.global_position + Vector2(0, -80), Color(0.72, 0.31, 1.0))
		return true
	if combo_shield_owned and _combo_shield_ready:
		_combo_shield_ready = false
		_combo_shield_cd_t = PowerUps.COMBO_SHIELD.cooldown
		SFX.play_shield_pop()
		screen_shake(10.0, 0.2)
		spawn_burst(runner.global_position, Color(0.2, 0.85, 1.0), 20)
		spawn_floating_text("SHIELD POP", runner.global_position + Vector2(0, -80), Color(0.2, 0.85, 1.0))
		return true
	return false

func _total_rate() -> float:
	var rate: float = 0.0
	for i in range(Generators.LIST.size()):
		var def: Dictionary = Generators.LIST[i]
		var count: int = int(owned.get(def.id, 0))
		rate += count * def.rate
	rate *= (1.0 + float(grindset_tokens) * GRINDSET_RATE_BONUS)
	return rate

func _award_aura(amount: float, burst_pos: Vector2, burst_color: Color) -> void:
	if level_id != "" and level_def.has("start_budget"):
		level_budget += amount
	elif level_id != "":
		level_resource += amount
	else:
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
		if tier >= 6:
			SFX.play_airhorn()
	elif combo > 0 and combo % 3 == 0:
		# Smaller, more frequent micro-popup between the big milestones -
		# keeps the screen busy without escalating to full slam treatment.
		spawn_toast("%d IN A ROW" % combo, Color(0.6, 1.0, 0.75))

func _on_pickup_spawned() -> void:
	if level_id != "":
		level_pickups_spawned += 1

func _on_pickup_collected(amount: float) -> void:
	if level_id != "" and not level_active:
		return
	level_pickups_collected += 1
	if level_def.has("decoy_chance"):
		# Level 8: goal is real pickups told apart from decoy NPCs, not a
		# generic collected-amount tally.
		level_counter += 1
	var final_amount: float = amount * (3.0 if _golden_touch_t > 0.0 else 1.0)
	_award_aura(final_amount, runner.global_position, Color(1.0, 0.85, 0.1))
	spawn_floating_text(Phrases.random_combo(), runner.global_position + Vector2(0, -100), Color(1, 0.9, 0.2))

func _on_runner_tapped(screen_pos: Vector2) -> void:
	if level_id != "" and not level_active:
		return
	if spawner.try_intercept_missile(screen_pos):
		return # handled as a missile intercept (see _on_missile_intercepted), not a tap-bonus
	if active_boss != null and active_boss.try_tap(screen_pos):
		return # handled as boss chip damage, not a tap-bonus
	if spawner.try_tap_drop(screen_pos):
		return # handled as a Falling Drop resolve (see _on_drop_collected), not a tap-bonus
	if _rizz_active:
		_rizz_taps_done += 1
		spawn_floating_text("%d/%d" % [_rizz_taps_done, _rizz_target_taps], screen_pos + Vector2(0, -50), Color(1.0, 0.5, 0.85))
		if _rizz_taps_done >= _rizz_target_taps:
			_end_rizz_check(true)
		# Falls through - a rizz-check tap still counts as a normal tap-bonus
		# too, no reason to make the two loops compete.
	# The literal "cookie clicker" action - tap/click the runner directly for
	# a small bonus, on top of (not instead of) lane pickups. Shares the same
	# combo/milestone escalation so rapid tapping between dodges is a real
	# second input loop layered onto the runner, not a separate menu.
	_award_aura(TAP_BONUS, screen_pos, Color(1.0, 0.65, 0.95))
	spawn_floating_text("+TAP", screen_pos + Vector2(0, -30), Color(1.0, 0.65, 0.95))

func _on_missile_intercepted(world_pos: Vector2, resource_color: Color) -> void:
	SFX.play_intercept()
	spawn_burst(world_pos, resource_color, 16)
	spawn_floating_text("+INTERCEPT", world_pos + Vector2(0, -30), resource_color)
	_award_aura(1.5, world_pos, resource_color)

func _on_missile_missed() -> void:
	if level_id != "" and not level_active:
		return
	if is_alpha_life:
		spawn_burst(runner.global_position, Color(1.0, 0.85, 0.2), 10)
		SFX.play_pickup()
		return
	total_fails += 1
	combo = 0
	_aura_gain_paused_t = AURA_GAIN_PAUSE
	FailFeedback.trigger(self)
	SFX.play_metal_pipe()
	# A missed missile was an active threat with a direct chance to stop it,
	# not a passive dodge miss - harder shake than a normal obstacle hit.
	screen_shake(34.0, 0.4)
	if level_id != "":
		level_fails += 1
		var fail_limit: int = level_def.get("fail_limit", -1)
		if fail_limit >= 0 and level_fails > fail_limit:
			_end_level(false)

func _on_chaos_burst_started() -> void:
	# Level 2: crank the general chaos-pass juice (item 7) to max for the
	# burst window - extra shake/toast on top of the already-automatic
	# run_speed-reactive camera shake and lane_track hue-cycle.
	screen_shake(7.0, 0.3)
	spawn_toast(Phrases.random_combo(), Color(0.9, 0.3, 0.9))
	if level_background:
		level_background.pulse()

func _on_obstacle_hit() -> void:
	if level_id != "" and not level_active:
		return
	if is_alpha_life:
		# Phased through - Alpha Life takes no fail penalty at all, just a
		# small "nothing can touch me" sting instead of the usual buzzer.
		spawn_burst(runner.global_position, Color(1.0, 0.85, 0.2), 14)
		SFX.play_pickup()
		return
	if _try_consume_obstacle_defense():
		return
	total_fails += 1
	combo = 0
	_aura_gain_paused_t = AURA_GAIN_PAUSE
	FailFeedback.trigger(self)

	if level_id != "":
		level_fails += 1
		var fail_limit: int = level_def.get("fail_limit", -1)
		if fail_limit >= 0 and level_fails > fail_limit:
			_end_level(false)

func _activate_alpha_life() -> void:
	is_alpha_life = true
	_alpha_life_t = ALPHA_LIFE_DURATION
	alpha_meter = 0.0
	runner.set_alpha(true)
	SFX.play_alpha_activate()
	SFX.play_alpha_loop()
	Music.set_drop(true)
	screen_shake(14.0, 0.25)
	flash_screen(Color(1.0, 0.85, 0.2, 0.35), 0.25)
	spawn_slam("ALPHA LIFE", Color(1.0, 0.85, 0.2))

func _deactivate_alpha_life() -> void:
	is_alpha_life = false
	_alpha_life_t = 0.0
	runner.set_alpha(false)
	SFX.stop_alpha_loop()
	Music.set_drop(false)

## Per-level music variants (.todo.md Audio polish round 3) - endless mode
## and every other level stay on Music's original "default" loop.
func _music_variant_for_level() -> String:
	if level_id == "sewer_sprint":
		return "calm"
	if level_id == "overdrive" or level_id == "algorithm_boss":
		return "dnb"
	return "default"

func _start_level() -> void:
	level_active = true
	level_elapsed = 0.0
	level_resource = 0.0
	level_counter = 0.0
	level_fails = 0
	level_pickups_spawned = 0
	level_pickups_collected = 0
	_rizz_active = false
	_rizz_taps_done = 0
	_rizz_target_taps = 0
	_rizz_window_t = 0.0
	if level_def.has("rizz_taps"):
		_rizz_next_t = randf_range(level_def.rizz_interval_min, level_def.rizz_interval_max)
	level_budget = level_def.get("start_budget", 0.0)
	_grindset_spike_t = 0.0
	if level_def.has("slow_duration"):
		_base_run_speed = RUN_SPEED_START * 0.55
	_pattern_active = false
	_prev_lane = runner.lane
	_prev_jumping = false
	_prev_sliding = false
	if level_def.has("pattern_len_min"):
		_pattern_next_t = PATTERN_GAP
	_glitch_active = false
	if level_def.has("glitch_interval"):
		_glitch_t = level_def.glitch_interval * 0.5 # first glitch comes sooner
		runner.set_controls_reversed(false)
	spawn_toast(level_def.name.to_upper(), level_def.resource_color)

func _check_level_progress() -> void:
	var duration: float = level_def.get("duration", 60.0)
	match level_def.goal_type:
		"survive":
			if level_elapsed >= level_def.goal_value:
				_end_level(true)
		"distance":
			if distance >= level_def.goal_value:
				_end_level(true)
			elif level_elapsed >= duration:
				_end_level(false)
		"count", "boss":
			if level_counter >= level_def.goal_value:
				_end_level(true)
			elif level_elapsed >= duration:
				_end_level(false)
		"retain_ratio":
			if level_elapsed >= duration:
				var ratio: float = 1.0 if level_pickups_spawned == 0 else float(level_pickups_collected) / float(level_pickups_spawned)
				_end_level(ratio >= level_def.goal_value)

func _level_goal_text() -> String:
	var duration: float = level_def.get("duration", 60.0)
	var time_left: int = int(maxf(duration - level_elapsed, 0.0))
	match level_def.goal_type:
		"survive":
			return "SURVIVE: %ds left" % int(maxf(level_def.goal_value - level_elapsed, 0.0))
		"distance":
			var fail_limit: int = level_def.get("fail_limit", -1)
			var fail_text: String = "  fails %d/%d" % [level_fails, fail_limit] if fail_limit >= 0 else ""
			return "%dm / %dm%s  (%ds left)" % [int(distance), int(level_def.goal_value), fail_text, time_left]
		"count":
			return "%d / %d  (%ds left)" % [int(level_counter), int(level_def.goal_value), time_left]
		"boss":
			return "%d / %d DEFEATED  (%ds left)" % [int(level_counter), int(level_def.goal_value), time_left]
		"retain_ratio":
			var ratio: float = 1.0 if level_pickups_spawned == 0 else float(level_pickups_collected) / float(level_pickups_spawned)
			return "RETAINING %d%% (need %d%%)  (%ds left)" % [int(ratio * 100.0), int(level_def.goal_value * 100.0), time_left]
	return ""

func _end_level(won: bool) -> void:
	if not level_active:
		return
	level_active = false
	aura += level_resource + level_budget
	Music.stop_gameplay()
	if is_alpha_life:
		_deactivate_alpha_life()
	spawner.stop_and_clear()
	lane_track.set_process(false)
	if level_background:
		level_background.set_process(false)
	if active_boss != null:
		active_boss.queue_free()
		active_boss = null

	if won:
		if not cleared_levels.get(level_id, false):
			cleared_levels[level_id] = true
		var ach_id: String = level_def.get("achievement_id", "")
		if ach_id != "" and not unlocked_achievements.get(ach_id, false):
			unlocked_achievements[ach_id] = true
			SFX.play_achievement()
			spawn_toast("ACHIEVEMENT: " + Achievements.get_level_desc(ach_id), Color(0.6, 0.8, 1.0))
		screen_shake(30.0, 0.4)
		flash_screen(Color(level_def.resource_color, 0.4), 0.3)
		spawn_burst(runner.global_position, level_def.resource_color, 40)
		SFX.play_level_clear()
		if level_id == "algorithm_boss":
			# Finale - biggest celebration the game has: a confetti-style
			# particle flood across the screen plus a unique victory phrase,
			# on top of the usual level-clear juice above.
			var vp_size: Vector2 = get_viewport().get_visible_rect().size
			for i in range(8):
				var t := get_tree().create_timer(i * 0.1)
				t.timeout.connect(func():
					var pos := Vector2(randf_range(80.0, vp_size.x - 80.0), randf_range(120.0, vp_size.y * 0.6))
					var col := Color(randf(), randf(), randf())
					spawn_burst(pos, col, 30)
				)
			screen_shake(42.0, 0.6)
			spawn_slam(Phrases.random_victory(), Color(1, 1, 1))
			SFX.play_anime_wow()
		result_card.show_result(true, level_def.name, level_def.get("badge_label", "CLEARED"), level_def.resource_color)
	else:
		screen_shake(22.0, 0.3)
		flash_screen(Color(1.0, 0.2, 0.2, 0.4), 0.3)
		SFX.play_level_fail()
		if level_elapsed <= 8.0:
			# Lost almost immediately, essentially zero progress made - the
			# rare "you REALLY failed" sting, not the common one below.
			SFX.play_coffin_dance()
		else:
			SFX.play_defeat_stab()
		result_card.show_result(false, level_def.name, "TRY AGAIN", Color(1.0, 0.3, 0.3))

	_save()

func _on_result_continue() -> void:
	get_tree().change_scene_to_file("res://scenes/LevelSelect.tscn")

func _spawn_boss() -> void:
	active_boss = BossEntity.new()
	world.add_child(active_boss)
	active_boss.setup(spawner.lane_xs, spawner, self, level_def.boss_sprite, level_def.get("boss_hp", 20.0), level_def.get("boss_flood_lanes", false))
	active_boss.defeated.connect(_on_boss_defeated)
	active_boss.attack_connected.connect(_on_boss_attack_connected)
	if level_background:
		level_background.pulse()
	spawn_toast("BOSS INCOMING", Color(1.0, 0.3, 0.3))
	SFX.play_bass_rumble()
	screen_shake(10.0, 0.2)

func _on_boss_defeated() -> void:
	level_counter += 1
	active_boss = null
	level_resource += 5.0
	SFX.play_boss_down()
	SFX.play_airhorn()
	screen_shake(28.0, 0.35)
	flash_screen(Color(1.0, 0.6, 0.2, 0.4), 0.3)
	spawn_burst(runner.global_position, level_def.resource_color, 30)
	spawn_slam("BOSS DOWN", Color(1.0, 0.6, 0.2))
	if level_background:
		level_background.pulse()

func _start_rizz_check() -> void:
	_rizz_active = true
	_rizz_window_t = level_def.rizz_window
	_rizz_taps_done = 0
	_rizz_target_taps = level_def.rizz_taps
	spawn_slam("RIZZ CHECK!", Color(1.0, 0.5, 0.85))
	SFX.play_rizz_check()

func _end_rizz_check(success: bool) -> void:
	_rizz_active = false
	if success:
		level_counter += 1
		spawn_toast("RIZZ CHECK PASSED (%d/%d)" % [int(level_counter), int(level_def.goal_value)], Color(1.0, 0.5, 0.85))
		SFX.play_combo_milestone()
	else:
		# Mini-fail: a light flash only, no stat penalty at all (item 4's
		# "never lose points" philosophy) - just a beat missed, not a hit.
		flash_screen(Color(1.0, 0.3, 0.3, 0.3), 0.2)
		SFX.play_sad_violin()
	_rizz_next_t = randf_range(level_def.rizz_interval_min, level_def.rizz_interval_max)

func _spawn_thief() -> void:
	var lane: int = randi() % spawner.lane_xs.size()
	spawner.stolen_lane = lane
	spawn_toast("FANUM TAX INCOMING", Color(0.4, 0.85, 0.5))

	var npc := Sprite2D.new()
	npc.texture = load("res://assets/sprites/gen_fanum_tax.png")
	npc.position = Vector2(-40, spawner.hit_y - 90.0)
	world.add_child(npc)
	var vp_w: float = get_viewport().get_visible_rect().size.x
	var tween := create_tween()
	tween.tween_property(npc, "position:x", vp_w + 40.0, 1.6)
	tween.tween_callback(func():
		npc.queue_free()
		spawner.stolen_lane = -1
	)

func _on_pickup_stolen(world_pos: Vector2) -> void:
	if level_id != "" and not level_active:
		return
	spawn_floating_text("STOLEN!", world_pos + Vector2(0, -20), Color(0.4, 0.85, 0.5))
	SFX.play_stinky()

## Falling Drops (.todo.md) - tapped in time, good or stinky. Missing a good
## drop is handled in _on_drop_landed() as a no-op (never lose points);
## missing a stinky one there is the actual threat.
func _on_drop_collected(kind: int, world_pos: Vector2) -> void:
	if level_id != "" and not level_active:
		return
	if kind == FallingDrop.Kind.GOOD:
		_apply_good_drop(world_pos)
	else:
		SFX.play_stinky()
		spawn_floating_text("PHEW", world_pos + Vector2(0, -20), Color(0.6, 1.0, 0.6))
		spawn_burst(world_pos, Color(0.45, 0.35, 0.15), 10)

func _on_drop_landed(kind: int, world_pos: Vector2) -> void:
	if level_id != "" and not level_active:
		return
	if kind == FallingDrop.Kind.GOOD:
		# No penalty (never lose points) - just a comedic "aww" beat, distinct
		# from a real fail, for leaving a free reward on the table.
		SFX.play_sad_trombone()
		spawn_floating_text("AWW", world_pos + Vector2(0, -20), Color(0.6, 0.9, 0.6))
		return
	SFX.play_stinky()
	flash_screen(Color(0.3, 0.5, 0.2, 0.25), 0.2)
	spawn_toast("STINKY LANDED", Color(0.55, 0.75, 0.35))
	_disable_random_defender(10.0)

## Free activation of a random consumable Power-up, or a temporary +1 NPC Goy
## tier if any are owned - always lands on something so a good drop never
## whiffs, even with an empty shop.
func _apply_good_drop(world_pos: Vector2) -> void:
	SFX.play_drop_good()
	spawn_burst(world_pos, Color(0.5, 1.0, 0.6), 20)
	spawn_floating_text("+GOOD DROP", world_pos + Vector2(0, -20), Color(0.5, 1.0, 0.6))

	var has_goy: bool = int(owned_defenders.get("npc_goy", 0)) > 0
	if has_goy and randf() < 0.5:
		_goy_boost_t = 30.0
		spawn_toast("GOOD DROP: NPC GOY +1 TIER (30s)", Color(0.5, 1.0, 0.6))
	elif randf() < 0.5:
		_overclock_t = maxf(_overclock_t, PowerUps.OVERCLOCK_SHIFT.duration)
		spawn_toast("GOOD DROP: FREE OVERCLOCK SHIFT", Color(0.5, 1.0, 0.6))
	else:
		_golden_touch_t = maxf(_golden_touch_t, PowerUps.GOLDEN_TOUCH.duration)
		spawn_toast("GOOD DROP: FREE GOLDEN TOUCH", Color(0.5, 1.0, 0.6))

## Falling Drops "stinky" landing - picks one random ready companion across
## every owned Defender (not species-wide) and freezes it.
func _disable_random_defender(duration: float) -> void:
	var candidates: Array = []
	for arr in _defender_companions.values():
		for c in arr:
			if is_instance_valid(c) and not c.disabled:
				candidates.append(c)
	if candidates.is_empty():
		return
	var chosen: DefenderCompanion = candidates[randi() % candidates.size()]
	chosen.set_disabled(true)
	var t := get_tree().create_timer(duration)
	t.timeout.connect(func():
		if is_instance_valid(chosen):
			chosen.set_disabled(false)
	)

func _update_pattern_tracking(delta: float) -> void:
	if not _pattern_active:
		_pattern_next_t -= delta
		if _pattern_next_t <= 0.0:
			_start_pattern()
	else:
		_pattern_window_t -= delta
		if runner.lane != _prev_lane:
			_check_pattern_input("right" if runner.lane > _prev_lane else "left")
		if runner.is_jumping and not _prev_jumping:
			_check_pattern_input("jump")
		if runner.is_sliding and not _prev_sliding:
			_check_pattern_input("slide")
		if _pattern_active and _pattern_window_t <= 0.0:
			_end_pattern(false)
	_prev_lane = runner.lane
	_prev_jumping = runner.is_jumping
	_prev_sliding = runner.is_sliding

func _start_pattern() -> void:
	_pattern_active = true
	_pattern_index = 0
	var length: int = randi_range(int(level_def.pattern_len_min), int(level_def.pattern_len_max))
	var options: Array = ["left", "right", "jump", "slide"]
	_pattern_sequence.clear()
	var icon_str: String = ""
	for i in range(length):
		var action: String = options[randi() % options.size()]
		_pattern_sequence.append(action)
		icon_str += PATTERN_ICONS[action] + " "
	spawn_slam(icon_str.strip_edges(), Color(0.95, 0.3, 0.75))
	SFX.play_rizz_check()
	_pattern_window_t = PATTERN_WINDOW

func _check_pattern_input(action: String) -> void:
	if not _pattern_active:
		return
	if action == _pattern_sequence[_pattern_index]:
		_pattern_index += 1
		spawn_floating_text(PATTERN_ICONS[action], runner.global_position + Vector2(0, -120), Color(0.95, 0.3, 0.75))
		if _pattern_index >= _pattern_sequence.size():
			_end_pattern(true)
	else:
		_end_pattern(false)

func _end_pattern(success: bool) -> void:
	_pattern_active = false
	if success:
		level_counter += 1
		spawn_toast("PATTERN LOCKED IN (%d/%d)" % [int(level_counter), int(level_def.goal_value)], Color(0.95, 0.3, 0.75))
		SFX.play_combo_milestone()
		if level_background:
			level_background.pulse()
	else:
		flash_screen(Color(0.95, 0.3, 0.75, 0.25), 0.2)
		SFX.play_bruh()
	_pattern_next_t = PATTERN_GAP

func _start_glitch() -> void:
	_glitch_active = true
	_glitch_t = level_def.glitch_duration
	runner.set_controls_reversed(true)
	if level_background:
		level_background.pulse()
	flash_edges(Color(0.3, 1.0, 0.8), 0.5)
	screen_shake(10.0, 0.3)
	spawn_slam("GLITCH!!", Color(0.3, 1.0, 0.8))
	SFX.play_glitch()
	SFX.play_emotional_damage()

func _end_glitch() -> void:
	_glitch_active = false
	_glitch_t = level_def.glitch_interval
	runner.set_controls_reversed(false)
	if level_background:
		level_background.pulse()
	spawn_toast("CONTROLS RESTORED", Color(0.3, 1.0, 0.8))

func _trigger_ramp_spike() -> void:
	var mitigated: bool = level_budget >= GRINDSET_SPIKE_COST
	if mitigated:
		level_budget -= GRINDSET_SPIKE_COST
		_base_run_speed = clampf(_base_run_speed + GRINDSET_SPIKE_SOFT, RUN_SPEED_START, RUN_SPEED_MAX)
		spawn_toast("SPENT %d CHIPS - SPIKE SOFTENED" % int(GRINDSET_SPIKE_COST), Color(0.9, 0.75, 0.2))
		SFX.play_buy()
	else:
		_base_run_speed = clampf(_base_run_speed + GRINDSET_SPIKE_HARD, RUN_SPEED_START, RUN_SPEED_MAX)
		spawn_toast("NO CHIPS LEFT - SPIKE HITS HARD", Color(1.0, 0.3, 0.3))
		SFX.play_fail()
	screen_shake(16.0, 0.3)
	flash_screen(Color(0.9, 0.75, 0.2, 0.3), 0.25)

func _on_boss_attack_connected() -> void:
	active_boss = null
	_end_level(false)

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

## Shop Rework (.todo.md) - Defenders. Buying the first copy of a Defender
## both deploys it and grants Tier 1 in the same purchase (see
## Defenders.count_cost_for's doc comment for why the costs line up).
func can_afford_defender_count(index: int) -> bool:
	var def: Dictionary = Defenders.LIST[index]
	var count: int = int(owned_defenders.get(def.id, 0))
	return aura >= Defenders.count_cost_for(index, count)

func buy_defender(index: int) -> void:
	var def: Dictionary = Defenders.LIST[index]
	var count: int = int(owned_defenders.get(def.id, 0))
	var cost: float = Defenders.count_cost_for(index, count)
	if aura < cost:
		return
	aura -= cost
	owned_defenders[def.id] = count + 1
	if int(defender_tier.get(def.id, 0)) == 0:
		defender_tier[def.id] = 1
	_spawn_defender_companion(index)
	shop.refresh()
	SFX.play_buy()
	spawn_toast(def.name + " DEPLOYED", Color(0.4, 1.0, 0.5))

func can_afford_defender_tier(index: int) -> bool:
	var def: Dictionary = Defenders.LIST[index]
	var tier: int = int(defender_tier.get(def.id, 0))
	if tier <= 0 or tier >= def.tiers.size():
		return false
	return aura >= Defenders.tier_cost_for(index, tier)

func buy_defender_tier(index: int) -> void:
	if not can_afford_defender_tier(index):
		return
	var def: Dictionary = Defenders.LIST[index]
	var tier: int = int(defender_tier.get(def.id, 0))
	aura -= Defenders.tier_cost_for(index, tier)
	defender_tier[def.id] = tier + 1
	var cooldown: float = Defenders.cooldown_for(index, tier + 1)
	for companion in _defender_companions.get(def.id, []):
		if is_instance_valid(companion):
			companion.set_tier(cooldown)
	shop.refresh()
	SFX.play_buy()
	spawn_toast(def.name + " UPGRADED", Color(0.4, 1.0, 0.5))

func _spawn_defender_companion(index: int) -> void:
	var def: Dictionary = Defenders.LIST[index]
	if not _defender_companions.has(def.id):
		_defender_companions[def.id] = []
	var arr: Array = _defender_companions[def.id]
	var companion := DefenderCompanion.new()
	world.add_child(companion)
	var tier: int = int(defender_tier.get(def.id, 1))
	companion.setup(def, runner, Defenders.cooldown_for(index, tier))
	arr.append(companion)

## Shop Rework - Aura Power-ups.
func can_afford_magnet() -> bool:
	if magnet_tier >= PowerUps.AURA_MAGNET.tiers.size():
		return false
	return aura >= PowerUps.AURA_MAGNET.tiers[magnet_tier].cost

func buy_magnet_tier() -> void:
	if not can_afford_magnet():
		return
	aura -= PowerUps.AURA_MAGNET.tiers[magnet_tier].cost
	magnet_tier += 1
	shop.refresh()
	SFX.play_buy()
	spawn_toast("AURA MAGNET " + ("ACTIVE" if magnet_tier == 1 else "UPGRADED"), Color(0.4, 1.0, 0.5))

func can_afford_combo_shield() -> bool:
	return not combo_shield_owned and aura >= PowerUps.COMBO_SHIELD.cost

func buy_combo_shield() -> void:
	if not can_afford_combo_shield():
		return
	aura -= PowerUps.COMBO_SHIELD.cost
	combo_shield_owned = true
	_combo_shield_ready = true
	shop.refresh()
	SFX.play_buy()
	spawn_toast("COMBO SHIELD ACTIVE", Color(0.4, 1.0, 0.5))

func can_afford_consumable(id: String) -> bool:
	var def: Dictionary = PowerUps.OVERCLOCK_SHIFT if id == "overclock_shift" else PowerUps.GOLDEN_TOUCH
	return aura >= def.cost

## Re-buyable - activating again while already active just refreshes the timer.
func activate_consumable(id: String) -> void:
	if not can_afford_consumable(id):
		return
	var def: Dictionary = PowerUps.OVERCLOCK_SHIFT if id == "overclock_shift" else PowerUps.GOLDEN_TOUCH
	aura -= def.cost
	if id == "overclock_shift":
		_overclock_t = def.duration
		spawn_toast("OVERCLOCK SHIFT ACTIVATED", Color(1.0, 0.6, 0.15))
	else:
		_golden_touch_t = def.duration
		spawn_toast("GOLDEN TOUCH ACTIVATED", Color(1.0, 0.85, 0.15))
	shop.refresh()
	SFX.play_buy()

func get_consumable_remaining(id: String) -> float:
	if id == "overclock_shift":
		return _overclock_t
	if id == "golden_touch":
		return _golden_touch_t
	return 0.0

func combo_shield_status_ready() -> bool:
	return _combo_shield_ready

## "Sigma Grindset Reset" - how many Grindset Tokens a reset would grant
## right now, based on lifetime total_collected this session.
func pending_grindset_tokens() -> int:
	return int(total_collected / GRINDSET_TOKENS_PER)

func can_prestige() -> bool:
	return pending_grindset_tokens() > 0

## Resets every session-only stat back to its declared default in exchange
## for permanent Grindset Tokens - the same currency the trimmed save blob
## (_save()/_load() below) now persists across relaunches alongside
## cleared_levels. No confirmation dialog (project hard rule against
## blocking popups); can_prestige() already gates the button so this never
## fires on a zero-token reset.
func prestige_reset() -> void:
	var earned: int = pending_grindset_tokens()
	if earned <= 0:
		return
	grindset_tokens += earned

	aura = 0.0
	total_collected = 0.0
	total_fails = 0.0
	combo = 0
	best_combo = 0
	owned.clear()
	unlocked_achievements.clear()
	owned_defenders.clear()
	defender_tier.clear()
	magnet_tier = 0
	combo_shield_owned = false
	_combo_shield_ready = true
	_combo_shield_cd_t = 0.0
	_overclock_t = 0.0
	_golden_touch_t = 0.0
	_goy_boost_t = 0.0
	for arr in _defender_companions.values():
		for companion in arr:
			if is_instance_valid(companion):
				companion.queue_free()
	_defender_companions.clear()

	shop.refresh()
	SFX.play_achievement()
	spawn_slam("GRINDSET RESET", Color(1.0, 0.75, 0.2))
	spawn_toast("+%d GRINDSET TOKEN%s (now %d)" % [earned, "" if earned == 1 else "S", grindset_tokens], Color(1.0, 0.75, 0.2))
	_save()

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

## Session-only progress (.todo.md Core UX) - the only things that survive
## quitting and relaunching are which levels have been cleared and banked
## Grindset Tokens. Aura, combo, every owned Generator/Defender/Power-up,
## and unlocked achievements all come back at zero every time the game
## (re)starts - they're already declared at their correct zero/empty
## defaults above, so there's nothing else to reset here.
func _save() -> void:
	SaveSystem.save({
		"cleared_levels": cleared_levels,
		"grindset_tokens": grindset_tokens,
	})

func _load() -> void:
	var data: Dictionary = SaveSystem.load_data()
	if data.is_empty():
		return
	cleared_levels = data.get("cleared_levels", {})
	grindset_tokens = int(data.get("grindset_tokens", 0))
	shop.refresh()
