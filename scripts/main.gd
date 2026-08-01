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

# Stinky Mode (.todo.md) - the punishment-side mirror of Alpha Life's reward
# state: three unlucky hits in a row (no successful pickup between them)
# earns a held green-brown screen tint + stink trail + drone instead of each
# hit reading the same as any other. Clears on the next successful pickup,
# same "one good moment breaks the bad streak" shape as everything else.
const STINKY_HIT_THRESHOLD := 3
const STINKY_TINT := Color(0.42, 0.4, 0.14)

# Hyperfocus (.todo.md Mode Stacking & Secret Synergies - "More modes to
# build toward") - triggered by a Combo Shield block landing during an
# already-high combo. No slow-motion (would trivialize the difficulty this
# whole section exists to raise) - just a strong "tunnel vision" vignette +
# desaturated HUD while everything on screen keeps moving at full speed.
# Undocumented like every other Mode Stacking synergy - no toast text, the
# visual/audio alone sells it.
const HYPERFOCUS_COMBO_THRESHOLD := 25
const HYPERFOCUS_DURATION := 4.0
var _hyperfocus_t: float = 0.0

# More cookie-clicker depth (.todo.md) - Click Multiplier upgrade line, the
# tap-the-runner half's own progression track (everything else in the shop
# only ever scaled the idle half). Same unbounded exponential cost-curve
# shape as Generators.cost_for.
const CLICK_MULT_BASE_COST := 200.0
const CLICK_MULT_GROWTH := 1.18
const CLICK_MULT_BONUS_PER_LEVEL := 0.15
var click_mult_owned: int = 0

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

# Overclocked Rizz (.todo.md Mode Stacking & Secret Synergies) - a mode
# nested inside Alpha Life: unlocked once rizz_check (Level 3) is cleared,
# can only be triggered while is_alpha_life is true, and cannot outlast it -
# no independent timer, _deactivate_alpha_life() force-clears it directly.
# The trigger button bounces around the screen DVD-logo-style while up
# (deliberately annoying - tapping it is the only way to make it stop) so
# it reads as another piece of chaos to deal with, not a calm menu button.
var is_overclocked_rizz: bool = false
var _rizz_button: Button
const RIZZ_BUTTON_SIZE := Vector2(170.0, 40.0)
const RIZZ_BUTTON_SPEED := 220.0
var _rizz_button_vel: Vector2 = Vector2.ZERO
var _rizz_button_active: bool = false
var _vp_size: Vector2 = Vector2.ZERO
# Feral Mode (.todo.md "More modes to build toward") unlock gate - counts
# lifetime Overclocked Rizz triggers across the whole session (carried by
# _snapshot_session()/_restore_session() same as everything else session-
# scoped), not just the current level/run.
const FERAL_MODE_RIZZ_UNLOCK_COUNT := 3
var _overclocked_rizz_trigger_count: int = 0
var _feral_mode_t: float = 0.0

# Endgame chaos ceiling (.todo.md) - near-permanent Alpha Life via three
# stacking shop upgrades, purely Aura-gated like everything else in the
# shop (nothing to do with cleared_levels). Battery/Generator are unbounded
# stacking counts (Generators.cost_for's exponential cost-curve shape, no
# fixed tier ladder like Defenders) so "max tier" is really "however many
# Aura can buy" - the cost wall is the real cap. Overflow is a one-time
# capstone gated on owning a minimum count of both, not just Aura.
const ALPHA_BATTERY_BASE_COST := 800.0
const ALPHA_BATTERY_GROWTH := 1.22
const ALPHA_BATTERY_BONUS_PER_LEVEL := 5.0 # seconds added to Alpha Life duration per level owned
const ALPHA_GENERATOR_BASE_COST := 1000.0
const ALPHA_GENERATOR_GROWTH := 1.22
const ALPHA_GENERATOR_METER_PER_LEVEL := 0.01 # added to ALPHA_METER_PER_AWARD per level owned
const ALPHA_GENERATOR_TRICKLE_PER_LEVEL := 0.003 # alpha_meter/sec passive trickle per level owned
const ALPHA_OVERFLOW_MIN_LEVEL := 10 # min Battery AND Generator levels owned to unlock
const ALPHA_OVERFLOW_COST := 5000000.0
const LEVEL12_AFK_TAP_THRESHOLD := 5 # see level12_afk_clear in achievements.gd
var alpha_battery_owned: int = 0
var alpha_generator_owned: int = 0
var alpha_overflow_owned: bool = false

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
var _goy_boost_stacks: int = 0 # Hidden synergy (.todo.md) - back-to-back good drops compound instead of refreshing

# Crazy Power-ups (.todo.md) - 5-Lane Expansion and Runner Clones, two more
# timed "consumable" Power-ups alongside Overclock Shift/Golden Touch above.
# lane_xs was local to _build_scene() before 5-Lane Expansion needed to
# mutate it later - Runner/Spawner/LaneTrack all hold the exact same Array
# object (GDScript Arrays are reference types), so mutating it in place here
# is instantly visible to all three without any of them needing new methods,
# other than LaneTrack, whose bands/dividers/rungs are pre-built Nodes, not
# read fresh every frame - see LaneTrack.resize() for that half.
const THREE_LANE_SPACING := 180.0
const FIVE_LANE_SPACING := 90.0
var lane_xs: Array = []
var _lane_center_x: float = 0.0
var _five_lane_t: float = 0.0
var _was_five_lane: bool = false
var _runner_clones_t: float = 0.0
var _was_runner_clones: bool = false
var _runner_clones: Array = [] # Array[Sprite2D], one per non-runner lane while active

# Level Mode (see .todo.md "NEXT PROJECT: Level Mode"). level_id == "" is
# endless mode - every branch below is gated on that so endless play is
# byte-for-byte the same as before Level Mode existed.
var level_id: String = ""
var level_def: Dictionary = {}
var level_active: bool = true
var level_elapsed: float = 0.0
var level_counter: float = 0.0 # generic goal-progress counter (rizz checks,
	# golems popped, patterns hit, real pickups told apart from decoys...)
var level_fails: int = 0
var level_pickups_spawned: int = 0
var level_pickups_collected: int = 0
var level_manual_taps: int = 0 # Endgame chaos ceiling (.todo.md) - see level12_afk_clear
var cleared_levels: Dictionary = {} # level id -> true

# Level 5 (Sigma Grindset Gauntlet) ramp-spike state - mitigating a spike
# spends real `aura` directly (same shared currency as every other level/
# endless mode), not a separate disposable pool.
var _grindset_spike_t: float = 0.0
const GRINDSET_SPIKE_COST := 15.0
const GRINDSET_SPIKE_HARD := 90.0
const GRINDSET_SPIKE_SOFT := 30.0

# Level 6 (Fanum Tax Heist) thief NPC state.
var _thief_t: float = 0.0

# Level 9 (Griddy Pattern Gauntlet) Simon-Says state. Watches Runner's public
# lane/is_jumping for edges rather than adding pattern-awareness to
# runner.gd itself, so Runner stays a dumb, reusable input surface.
const PATTERN_ICONS := {"left": "<", "right": ">", "jump": "^"}
const PATTERN_WINDOW := 4.0
const PATTERN_GAP := 4.0
var _pattern_active: bool = false
var _pattern_next_t: float = 0.0
var _pattern_window_t: float = 0.0
var _pattern_sequence: Array = []
var _pattern_index: int = 0
var _prev_lane: int = 1
var _prev_jumping: bool = false
var pattern_prompt: PatternPrompt = null # built in _build_scene() only for level_def.has("pattern_len_min")

# Level 10 (Glitch NPC Override) control-remap state.
var _glitch_active: bool = false
var _glitch_t: float = 0.0

var level_background: LevelBackground
# Scenery & Background Overhaul (.todo.md) - endless-only theme rotation;
# Level Mode's level_def.background_theme never changes mid-run so these
# stay unused/irrelevant there.
const ENDLESS_BACKGROUND_DISTANCE := 2200.0
var _endless_background_theme: String = ""
var _endless_background_next_distance: float = 0.0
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

# Bonus Targets (.todo.md More on-screen interactive chaos) - a short-lived
# off-lane clickable icon with a shrinking ring timer, layered on top of
# (not replacing) the existing runner-tap bonus loop. Stationary in screen
# space, spawned/tap-resolved directly here rather than through Spawner
# since it's deliberately off the lane pipeline entirely.
const BONUS_TARGET_INTERVAL_MIN := 7.0
const BONUS_TARGET_INTERVAL_MAX := 12.0
# Late-Game Screen Clutter (.todo.md) - both ends of the interval shrink
# toward these as spawner.drop_progress() climbs, so targets compete for
# attention more often lategame instead of staying flat all run - see
# _bonus_target_interval() below.
const BONUS_TARGET_INTERVAL_MIN_LATE := 4.0
const BONUS_TARGET_INTERVAL_MAX_LATE := 7.0
const BONUS_TARGET_WINDOW := 2.5
const BONUS_TARGET_REWARD := 3.0
const BONUS_TARGET_RADIUS := 40.0
var _bonus_target_next_t: float = 0.0
var _bonus_target: BonusTarget = null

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
var stinky_edge_rect: ColorRect
var hyperfocus_edge_rect: ColorRect
var alpha_layer: CanvasLayer
var alpha_border_rect: ColorRect

var _hit_streak: int = 0
var _stinky_active: bool = false

# Reactive commentary (.todo.md Fresh Ideas) - pattern-detection on top of
# Phrases.gd's generic random pool, using the same spawn_toast plumbing
# every other announcement already goes through.
var _last_hit_kind: String = "" # "obstacle" or "missile" - cleared on any successful pickup
var _crate_streak: int = 0 # consecutive Mystery Crates opened with no fail in between

# Ghost replay (.todo.md Fresh Ideas) - endless mode only (scope decision -
# Level Mode's fixed per-level goals don't map as cleanly onto "your best
# run"). GameState.ghost_recording/ghost_best_combo are session-scoped
# static vars (see game_state.gd), not part of the per-level session
# snapshot - a translucent ghost from whichever endless run holds the
# current best combo plays back alongside the live one; beating it fires a
# one-shot celebration. ghost_recording is just Array[int] lane indices
# sampled at GHOST_SAMPLE_INTERVAL - simple enough it doesn't need
# timestamps as long as playback advances at that same fixed interval.
const GHOST_SAMPLE_INTERVAL := 0.15
var _ghost_recording: Array = []
var _ghost_sample_t: float = 0.0
var _ghost_playback: Array = []
var _ghost_playback_index: int = 0
var _ghost_sprite: Sprite2D = null
var _ghost_target_combo: int = 0
var _ghost_beaten: bool = false

# Music attribution shuffle (.todo.md "Use Real Audio Clips And Meme
# Songs") - endless mode only, Level Mode's attribution is set once and
# never changes mid-level (see hud.set_music_attribution() call in _ready()).
const MUSIC_ATTRIBUTION_SHUFFLE_INTERVAL := 120.0
var _music_attribution_t: float = 0.0

func _ready() -> void:
	randomize()
	level_id = GameState.pending_level_id
	GameState.pending_level_id = ""
	level_def = LevelDefs.get_def(level_id) if level_id != "" else {}
	_build_scene()
	_load()
	_restore_session()
	_connect_signals()
	_start_autosave()
	_bonus_target_next_t = _bonus_target_interval()
	Music.play_gameplay(_music_variant_for_level())
	if level_id == "":
		_apply_vibe_of_the_day()
		_setup_ghost_replay()
		hud.set_music_attribution(MemeAudio.random_song())
	else:
		hud.set_music_attribution(MemeAudio.song_for_level(level_def.get("index", 1)))
	if level_id != "":
		_start_level()

func _build_scene() -> void:
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	_vp_size = vp_size

	world = Node2D.new()
	add_child(world)

	camera = Camera2D.new()
	# FIXED_TOP_LEFT keeps world (0,0) mapped to screen top-left, matching
	# the plain viewport-pixel coordinates used for lanes/spawn/hit_y below.
	camera.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	camera.position = Vector2.ZERO
	add_child(camera)
	camera.make_current()

	_lane_center_x = vp_size.x / 2.0
	lane_xs = [_lane_center_x - THREE_LANE_SPACING, _lane_center_x, _lane_center_x + THREE_LANE_SPACING]
	var base_y: float = vp_size.y - 160.0

	level_background = LevelBackground.new()
	world.add_child(level_background)
	if level_id != "":
		level_background.setup(level_def.background_theme, vp_size)
	else:
		# Give endless mode a real background (.todo.md Scenery & Background
		# Overhaul) - endless has no level_def.background_theme, so it starts
		# on a random pick from LevelBackground.ENDLESS_THEMES; _process()
		# below rotates to a fresh one every ENDLESS_BACKGROUND_DISTANCE so a
		# long run doesn't stay visually static the whole time.
		_endless_background_theme = _pick_endless_theme("")
		level_background.setup(_endless_background_theme, vp_size)
		_endless_background_next_distance = distance + ENDLESS_BACKGROUND_DISTANCE

	lane_track = LaneTrack.new()
	world.add_child(lane_track)
	lane_track.setup(lane_xs, vp_size)
	lane_track.set_accent_color(level_background.accent_color())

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

	_build_menu_button(vp_size)
	if OS.is_debug_build():
		_build_dev_button(vp_size)
	_build_rizz_button(vp_size)

	toasts = Toast.new()
	add_child(toasts)

	slam = BigSlam.new()
	add_child(slam)

	if level_id != "":
		result_card = LevelResultCard.new()
		add_child(result_card)
		result_card.continue_pressed.connect(_on_result_continue)

	if level_def.has("pattern_len_min"):
		pattern_prompt = PatternPrompt.new()
		add_child(pattern_prompt)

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

	# Stinky Mode's own instance of the same edge-vignette shader, held at a
	# steady intensity every frame (see _process below) rather than tweened -
	# a dedicated rect so it never fights edge_rect's per-hit pulse above
	# (FailFeedback.trigger() calls flash_edges() on every single hit,
	# stinky-streak or not).
	stinky_edge_rect = ColorRect.new()
	stinky_edge_rect.size = vp_size
	stinky_edge_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var stinky_mat := ShaderMaterial.new()
	stinky_mat.shader = load("res://assets/shaders/edge_vignette.gdshader")
	stinky_mat.set_shader_parameter("tint", STINKY_TINT)
	stinky_mat.set_shader_parameter("intensity", 0.0)
	stinky_edge_rect.material = stinky_mat
	flash_layer.add_child(stinky_edge_rect)

	# Hyperfocus (.todo.md Mode Stacking) - its own rect/shader for the same
	# reason stinky_edge_rect gets one: a held-and-faded value that must
	# never fight edge_rect's per-hit pulse.
	hyperfocus_edge_rect = ColorRect.new()
	hyperfocus_edge_rect.size = vp_size
	hyperfocus_edge_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hyperfocus_mat := ShaderMaterial.new()
	hyperfocus_mat.shader = load("res://assets/shaders/hyperfocus_vignette.gdshader")
	hyperfocus_mat.set_shader_parameter("intensity", 0.0)
	hyperfocus_edge_rect.material = hyperfocus_mat
	flash_layer.add_child(hyperfocus_edge_rect)

## Endless background rotation (.todo.md Scenery & Background Overhaul) -
## never immediately repeats whatever theme it's leaving (exclude == "" on
## the very first pick, when there's nothing to avoid yet).
func _pick_endless_theme(exclude: String) -> String:
	var themes: Array = LevelBackground.ENDLESS_THEMES
	var choices: Array = themes if exclude == "" else themes.filter(func(t): return t != exclude)
	return choices[randi() % choices.size()]

## Vibe of the Day (.todo.md Fresh Ideas) - endless mode only. Deterministic
## per-calendar-day (same modifier all day for everyone, not re-rolled every
## run) via a day-index seed rather than main.gd's own randi()/randf() -
## those already got randomize()'d per-run above and would defeat the
## point. Same modifier-flag shape Level Mode's level_def already uses
## (a small fixed set of named twists), just applied straight to Runner/
## world here instead of read by Spawner - "none" is a real 4th outcome so
## most-but-not-all days actually carry a twist.
const VIBE_MODIFIERS := ["mirrored", "pink", "high_jump", "none"]
const VIBE_HIGH_JUMP_HEIGHT := 150.0
const VIBE_PINK_TINT := Color(1.3, 0.75, 1.2)

func _vibe_of_the_day() -> String:
	var date: Dictionary = Time.get_date_dict_from_system()
	var day_index: int = int(date.year) * 400 + int(date.month) * 31 + int(date.day)
	return VIBE_MODIFIERS[day_index % VIBE_MODIFIERS.size()]

func _apply_vibe_of_the_day() -> void:
	match _vibe_of_the_day():
		"mirrored":
			runner.set_controls_reversed(true)
			spawn_toast("VIBE OF THE DAY: MIRRORED CONTROLS", Color(0.6, 0.8, 1.0))
		"pink":
			world.modulate = VIBE_PINK_TINT
			spawn_toast("VIBE OF THE DAY: EVERYTHING PINK", Color(1.0, 0.6, 0.9))
		"high_jump":
			runner.jump_height = VIBE_HIGH_JUMP_HEIGHT
			spawn_toast("VIBE OF THE DAY: HIGH JUMP", Color(0.6, 1.0, 0.7))
		_:
			pass # "none" - no twist today

## Ghost replay (.todo.md Fresh Ideas) - snapshots whatever combo the
## previous best endless run reached (0 if this is the first endless run
## this session, in which case there's nothing to race/beat) and, if a
## recording exists, spawns the translucent ghost sprite to play it back.
func _setup_ghost_replay() -> void:
	_ghost_target_combo = GameState.ghost_best_combo
	if GameState.ghost_recording.is_empty():
		return
	_ghost_playback = GameState.ghost_recording.duplicate()
	_ghost_sprite = Sprite2D.new()
	_ghost_sprite.texture = load("res://assets/sprites/runner.png")
	_ghost_sprite.centered = false
	_ghost_sprite.modulate = Color(0.5, 0.85, 1.0, 0.35)
	_ghost_sprite.position = Vector2(spawner.lane_xs[clampi(_ghost_playback[0], 0, spawner.lane_xs.size() - 1)] - 32.0, runner.position.y - 100.0)
	_ghost_sprite.z_index = -1
	world.add_child(_ghost_sprite)

## Records this run's own lane history, advances ghost playback in lockstep
## (same fixed sample interval both directions), keeps GameState's stored
## best recording up to date live the moment this run's best_combo actually
## surpasses it, and fires the one-shot "beat the ghost" celebration
## against _ghost_target_combo - the value frozen at this run's start, not
## the (possibly still climbing) live GameState value, so the comparison
## stays meaningful throughout the run instead of a moving target.
func _update_ghost_replay(delta: float) -> void:
	_ghost_sample_t += delta
	if _ghost_sample_t >= GHOST_SAMPLE_INTERVAL:
		_ghost_sample_t = 0.0
		_ghost_recording.append(runner.lane)
		if best_combo > GameState.ghost_best_combo:
			GameState.ghost_best_combo = best_combo
			GameState.ghost_recording = _ghost_recording.duplicate()
		if _ghost_sprite != null and is_instance_valid(_ghost_sprite):
			_ghost_playback_index += 1
			if _ghost_playback_index >= _ghost_playback.size():
				_ghost_sprite.queue_free()
				_ghost_sprite = null
			else:
				var ghost_lane: int = clampi(_ghost_playback[_ghost_playback_index], 0, spawner.lane_xs.size() - 1)
				_ghost_sprite.position.x = spawner.lane_xs[ghost_lane] - 32.0

	if _ghost_sprite != null and is_instance_valid(_ghost_sprite):
		_ghost_sprite.position.y = runner.position.y - 100.0

	if _ghost_target_combo > 0 and not _ghost_beaten and combo > _ghost_target_combo:
		_ghost_beaten = true
		SFX.play_achievement()
		screen_shake(16.0, 0.25)
		spawn_slam("GHOST BEATEN!", Color(0.5, 0.85, 1.0))

## "MENU" button (.todo.md Core UX) - the only way back to TitleScreen.tscn
## mid-run before this existed was quitting the app outright. Same non-modal
## CanvasLayer-overlay-on-top-of-the-still-running-game pattern ShopOverlay's
## SHOP toggle already uses; no "are you sure?" confirmation needed since
## leaving a run costs nothing (session-only progress, see _save()/_load()).
## Parked bottom-right, as far from SHOP's top-left corner as the screen
## allows, so an idle thumb near SHOP can't misfire it.
func _build_menu_button(vp_size: Vector2) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)

	var btn := Button.new()
	btn.text = "MENU"
	btn.position = Vector2(vp_size.x - 110.0, vp_size.y - 64.0)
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

## Overclocked Rizz's trigger (.todo.md Mode Stacking) - always built, but
## kept invisible until _process() shows it (unlocked + Alpha Life active +
## not already triggered) rather than gating construction, since
## cleared_levels isn't loaded yet at _build_scene() time (_load() runs
## after it in _ready()). Starting position/size only - once visible,
## _process() takes over position every frame (DVD-logo bounce).
func _build_rizz_button(vp_size: Vector2) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)

	_rizz_button = Button.new()
	_rizz_button.text = "OVERCLOCK RIZZ"
	_rizz_button.position = Vector2(vp_size.x - RIZZ_BUTTON_SIZE.x - 20.0, 64.0)
	_rizz_button.size = RIZZ_BUTTON_SIZE
	_rizz_button.visible = false
	_rizz_button.add_theme_font_size_override("font_size", 13)
	_rizz_button.add_theme_color_override("font_color", Color(1, 1, 1))
	var rizz_style := StyleBoxFlat.new()
	rizz_style.bg_color = Color(1.0, 0.2, 0.75)
	rizz_style.set_corner_radius_all(10)
	_rizz_button.add_theme_stylebox_override("normal", rizz_style)
	_rizz_button.add_theme_stylebox_override("hover", rizz_style)
	_rizz_button.add_theme_stylebox_override("pressed", rizz_style)
	_rizz_button.pressed.connect(_activate_overclocked_rizz)
	layer.add_child(_rizz_button)

## Dev-only cheat button - only ever built when OS.is_debug_build() is true
## (running from the editor or a debug export), so it never ships in a
## release build. Lets a maxed-out economy be reached instantly, for testing
## level-to-level progression (does cleared_levels/unlock chaining work,
## does a level actually clear) without grinding the real idle-game curve
## first. Parked top-right, mirroring SHOP's top-left row, in a distinct
## color so it never reads as a real gameplay button.
func _build_dev_button(vp_size: Vector2) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)

	var btn := Button.new()
	btn.text = "DEV MAX"
	btn.position = Vector2(vp_size.x - 130.0, 130.0)
	btn.size = Vector2(110, 40)
	btn.add_theme_font_size_override("font_size", 14)
	btn.add_theme_color_override("font_color", Color(1, 1, 1))
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.55, 0.25, 0.85)
	style.set_corner_radius_all(10)
	btn.add_theme_stylebox_override("normal", style)
	btn.add_theme_stylebox_override("hover", style)
	btn.add_theme_stylebox_override("pressed", style)
	btn.pressed.connect(_dev_max_everything)
	layer.add_child(btn)

## Dev cheat (see _build_dev_button() above) - instantly maxes the whole
## session economy: a huge Aura bank, every Generator bought up, every
## Defender owned at max count/tier with companions spawned to match, Aura
## Magnet at max tier, and Combo Shield unlocked. Consumables (Overclock
## Shift/Golden Touch) are deliberately left alone - with the Aura bank this
## big they're one shop tap away, no need to force-activate timers the
## player didn't ask for. Doesn't touch cleared_levels - the whole point is
## still clearing levels for real, just without the economy grind gating it.
const DEV_MAX_GENERATOR_COUNT := 25
const DEV_MAX_DEFENDER_COUNT := 3

func _dev_max_everything() -> void:
	aura = maxf(aura, 1000000000.0)

	for i in range(Generators.LIST.size()):
		var def: Dictionary = Generators.LIST[i]
		owned[def.id] = maxi(int(owned.get(def.id, 0)), DEV_MAX_GENERATOR_COUNT)

	for i in range(Defenders.LIST.size()):
		var def: Dictionary = Defenders.LIST[i]
		var target_tier: int = def.tiers.size()
		defender_tier[def.id] = target_tier
		owned_defenders[def.id] = maxi(int(owned_defenders.get(def.id, 0)), DEV_MAX_DEFENDER_COUNT)
		var arr: Array = _defender_companions.get(def.id, [])
		while arr.size() < int(owned_defenders[def.id]):
			_spawn_defender_companion(i)
			arr = _defender_companions[def.id]
		var cooldown: float = Defenders.cooldown_for(i, target_tier)
		for companion in arr:
			if is_instance_valid(companion):
				companion.set_tier(cooldown)

	magnet_tier = PowerUps.AURA_MAGNET.tiers.size()
	combo_shield_owned = true
	_combo_shield_ready = true
	_combo_shield_cd_t = 0.0

	shop.refresh()
	SFX.play_achievement()
	spawn_slam("DEV MAX", Color(0.75, 0.4, 1.0))
	spawn_toast("DEV: EVERYTHING MAXED", Color(0.75, 0.4, 1.0))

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
	if is_overclocked_rizz:
		SFX.stop_overclocked_rizz_loop()
	if _overclock_t > 0.0:
		SFX.stop_overclock_loop()
	if _stinky_active:
		SFX.stop_stinky_loop()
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
	spawner.crate_opened.connect(_on_crate_opened)
	spawner.near_miss.connect(_on_near_miss)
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
	if level_id == "" and distance >= _endless_background_next_distance:
		# Endless has no level boundary to naturally re-theme at, so it
		# rotates on distance instead - never repeats the theme it's leaving.
		_endless_background_theme = _pick_endless_theme(_endless_background_theme)
		level_background.set_theme(_endless_background_theme)
		lane_track.set_accent_color(level_background.accent_color())
		_endless_background_next_distance = distance + ENDLESS_BACKGROUND_DISTANCE
	spawner.golden_touch_active = _golden_touch_t > 0.0

	if is_alpha_life:
		_alpha_life_t -= delta
		if _alpha_life_t <= 0.0:
			_deactivate_alpha_life()

	var idle_rate: float = _total_rate()
	if _overclock_t > 0.0:
		idle_rate *= 2.0
	if is_overclocked_rizz:
		# Stacks multiplicatively with Overclock Shift's own doubling above
		# (.todo.md Mode Stacking) - Alpha Life + Overclock Shift +
		# Overclocked Rizz together is a real, undocumented 4x moment.
		idle_rate *= 2.0
	if _feral_mode_t > 0.0:
		# Feral Mode's reward half - stacks multiplicatively same as every
		# other rate modifier above, on top of whatever else is running.
		idle_rate *= 3.0
	if level_id != "" and level_def.has("no_idle_income"):
		# Level 5: no passive income at all - the only income is whatever's
		# collected on-track (paid into real `aura`, same as every other
		# level/endless mode - see _award_aura()).
		idle_rate = 0.0
	if _aura_gain_paused_t > 0.0:
		_aura_gain_paused_t = maxf(0.0, _aura_gain_paused_t - delta)
	else:
		aura += idle_rate * delta

	_update_power_ups(delta)
	_update_defenders(delta)
	_update_bonus_target(delta)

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
	# Reactive runner appearance (.todo.md Fresh Ideas) - combo folded into
	# the same "hype" signal Music/camera already read off speed_intensity
	# alone, so a big combo reads as hype even early in a run before
	# run_speed has climbed - spawner.run_progress deliberately stays fed by
	# plain speed_intensity above, so this never touches spawn density/
	# difficulty, only the audio/camera/runner feedback layer.
	var combo_hype: float = clampf(float(combo) / 25.0, 0.0, 1.0)
	var hype: float = maxf(speed_intensity, combo_hype)
	var micro_strength: float = hype * 2.5
	var micro_offset := Vector2(randf_range(-micro_strength, micro_strength), randf_range(-micro_strength, micro_strength))
	camera.offset = burst_offset + micro_offset
	runner.set_hype(hype)
	runner.set_power_tier(_runner_power_tier())

	# Boss-fight musical intensity (.todo.md Audio polish round 3) - reads as
	# musically bigger while a boss is up. Alpha Life deliberately does NOT
	# route through this anymore - see Music.set_drop()'s doc comment for why.
	Music.set_intensity(1.0 if active_boss != null else hype)

	var alpha_mat: ShaderMaterial = alpha_border_rect.material
	var alpha_intensity: float = 0.0
	if is_alpha_life:
		alpha_intensity = 1.6 if is_overclocked_rizz else 1.0
	alpha_mat.set_shader_parameter("intensity", alpha_intensity)

	_update_rizz_button(delta)

	var stinky_mat: ShaderMaterial = stinky_edge_rect.material
	stinky_mat.set_shader_parameter("intensity", 1.0 if _stinky_active else 0.0)

	if _hyperfocus_t > 0.0:
		_hyperfocus_t = maxf(0.0, _hyperfocus_t - delta)
	# Fades out over the final second rather than snapping off - fully held
	# at 1.0 for the rest of the duration, matching Stinky Mode's held-value
	# shape above but with a graceful tail instead of a hard cut.
	var hyperfocus_intensity: float = clampf(_hyperfocus_t, 0.0, 1.0)
	var hyperfocus_mat: ShaderMaterial = hyperfocus_edge_rect.material
	hyperfocus_mat.set_shader_parameter("intensity", hyperfocus_intensity)
	hud.set_hyperfocus(hyperfocus_intensity > 0.0)

	hud.update_state(aura, combo, best_combo, int(distance), int(total_fails), idle_rate, _aura_gain_paused_t > 0.0)
	hud.update_alpha(alpha_meter, is_alpha_life, maxf(_alpha_life_t, 0.0), alpha_life_duration())
	# Brainrot meter (.todo.md Fresh Ideas) - same threshold achievements.gd's
	# chaos_overload fires at, so the bar visibly maxes out exactly when that
	# achievement pops.
	hud.update_brainrot(_active_chaos_system_count(), 5)
	_check_achievements()

	if level_id == "":
		_update_ghost_replay(delta)
		_music_attribution_t += delta
		if _music_attribution_t >= MUSIC_ATTRIBUTION_SHUFFLE_INTERVAL:
			_music_attribution_t = 0.0
			hud.set_music_attribution(MemeAudio.random_song())

	if level_id != "":
		level_elapsed += delta
		hud.update_level(level_def.name, level_def.resource_color, _level_goal_text(), _level_progress_ratio())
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
	if _feral_mode_t > 0.0:
		_feral_mode_t = maxf(0.0, _feral_mode_t - delta)
	spawner.feral_mode_active = _feral_mode_t > 0.0
	if _goy_boost_t > 0.0:
		_goy_boost_t = maxf(0.0, _goy_boost_t - delta)
		if _goy_boost_t <= 0.0:
			_goy_boost_stacks = 0

	var is_overclock_now: bool = _overclock_t > 0.0
	if is_overclock_now and not _was_overclock:
		SFX.play_overclock_loop()
	elif not is_overclock_now and _was_overclock:
		SFX.stop_overclock_loop()
	_was_overclock = is_overclock_now
	runner.set_overclock(is_overclock_now)
	hud.set_overclock(is_overclock_now)
	runner.set_golden(_golden_touch_t > 0.0)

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

	if _five_lane_t > 0.0:
		_five_lane_t = maxf(0.0, _five_lane_t - delta)
	var is_five_lane_now: bool = _five_lane_t > 0.0
	if is_five_lane_now and not _was_five_lane:
		_activate_five_lane()
	elif not is_five_lane_now and _was_five_lane:
		_deactivate_five_lane()
	_was_five_lane = is_five_lane_now

	if _runner_clones_t > 0.0:
		_runner_clones_t = maxf(0.0, _runner_clones_t - delta)
	var is_clones_now: bool = _runner_clones_t > 0.0
	if is_clones_now and not _was_runner_clones:
		_spawn_runner_clones()
	elif not is_clones_now and _was_runner_clones:
		_clear_runner_clones()
	_was_runner_clones = is_clones_now
	if is_clones_now:
		_update_runner_clone_positions()

	# Alpha Generator's small passive trickle (.todo.md Endgame chaos
	# ceiling) - same overflow-guard shape as _award_aura()'s meter charge:
	# frozen mid-Alpha-Life unless Alpha Overflow is owned.
	if alpha_generator_owned > 0 and (not is_alpha_life or alpha_overflow_owned):
		alpha_meter = clampf(alpha_meter + float(alpha_generator_owned) * ALPHA_GENERATOR_TRICKLE_PER_LEVEL * delta, 0.0, 1.0)
		if alpha_meter >= 1.0:
			_activate_alpha_life()

## 5-Lane Expansion (.todo.md Crazy Power-ups) - grows lane_xs from 3 to 5
## entries in place (Runner/Spawner already read whatever's currently in the
## shared Array, LaneTrack needs an explicit resize() since its bands/
## dividers/rungs are pre-built Nodes). Re-centers the runner on the new
## middle lane rather than trying to preserve an old 3-lane index that
## doesn't map cleanly onto 5 - LANE_LERP_SPEED slides it there smoothly,
## no jarring teleport.
func _activate_five_lane() -> void:
	lane_xs.clear()
	lane_xs.append_array([
		_lane_center_x - FIVE_LANE_SPACING * 2.0,
		_lane_center_x - FIVE_LANE_SPACING,
		_lane_center_x,
		_lane_center_x + FIVE_LANE_SPACING,
		_lane_center_x + FIVE_LANE_SPACING * 2.0,
	])
	runner.lane = 2
	runner.target_x = lane_xs[2]
	lane_track.resize(lane_xs)

func _deactivate_five_lane() -> void:
	lane_xs.clear()
	lane_xs.append_array([_lane_center_x - THREE_LANE_SPACING, _lane_center_x, _lane_center_x + THREE_LANE_SPACING])
	runner.lane = 1
	runner.target_x = lane_xs[1]
	lane_track.resize(lane_xs)
	spawn_toast("5-LANE EXPANSION ENDED", Color(0.4, 0.75, 1.0))

## Runner Clones (.todo.md Crazy Power-ups) - one translucent, reduced-scale
## runner.png per lane the real runner ISN'T currently in. spawner.gd's
## _resolve() auto-collects any pickup that reaches a clone_lanes entry
## (same _on_pickup_collected award as a real collect) but never touches
## obstacles there - the real runner still dodges normally in its own lane.
func _spawn_runner_clones() -> void:
	_clear_runner_clones()
	for i in range(spawner.lane_xs.size()):
		if i == runner.lane:
			continue
		var clone := Sprite2D.new()
		clone.texture = load("res://assets/sprites/runner.png")
		clone.centered = false
		clone.modulate = Color(1, 1, 1, 0.4)
		clone.scale = Vector2(0.8, 0.8)
		clone.z_index = -1
		clone.position = Vector2(spawner.lane_xs[i] - 32.0 * 0.8, runner.position.y - 100.0 * 0.8)
		world.add_child(clone)
		_runner_clones.append(clone)
	spawner.clone_lanes = _clone_lanes()

## Re-syncs clone x-positions/lane set every frame while active, so a lane
## switch by the real runner during the timer (or a mid-timer 5-Lane
## Expansion changing lane_xs.size() entirely) doesn't leave stale clones
## sitting in the wrong place.
func _update_runner_clone_positions() -> void:
	var lanes: Array = _clone_lanes()
	if lanes.size() != _runner_clones.size():
		_spawn_runner_clones()
		return
	for idx in range(lanes.size()):
		if is_instance_valid(_runner_clones[idx]):
			_runner_clones[idx].position = Vector2(spawner.lane_xs[lanes[idx]] - 32.0 * 0.8, runner.position.y - 100.0 * 0.8)
	spawner.clone_lanes = lanes

func _clear_runner_clones() -> void:
	for clone in _runner_clones:
		if is_instance_valid(clone):
			clone.queue_free()
	_runner_clones.clear()
	spawner.clone_lanes = []

func _clone_lanes() -> Array:
	var lanes: Array = []
	for i in range(spawner.lane_xs.size()):
		if i != runner.lane:
			lanes.append(i)
	return lanes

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
				# Hidden synergy (.todo.md Mode Stacking) - stacked back-to-
				# back good drops push the override past a flat +1.
				var boost_tiers: int = maxi(_goy_boost_stacks, 1)
				var boosted_tier: int = clampi(int(defender_tier.get(def.id, 0)) + boost_tiers, 1, def.tiers.size())
				companion.set_boost(_goy_boost_t > 0.0, Defenders.cooldown_for(i, boosted_tier))
			if companion.trigger == "projectile" and companion.is_ready():
				if spawner.auto_intercept_one():
					companion.consume()
					SFX.play_goy_pew()
					spawn_burst(companion.global_position, Color(0.3, 0.9, 1.0), 12)
					# Hidden synergy (.todo.md Mode Stacking) - a maxed Goy
					# swarm auto-intercepting during Overclocked Rizz has a
					# small chance to spawn its own free good drop, instead
					# of just surviving.
					if def.id == "npc_goy" and is_overclocked_rizz and int(defender_tier.get(def.id, 0)) >= def.tiers.size() and randf() < 0.15:
						spawner.spawn_forced_good_drop()

## Bonus Targets (.todo.md More on-screen interactive chaos) - one at a time;
## a miss just fades out (never lose points) and the next one is scheduled
## the same as a hit, so whiffing one doesn't compound into a drought.
func _update_bonus_target(delta: float) -> void:
	if _bonus_target != null:
		if not is_instance_valid(_bonus_target):
			_bonus_target = null
		elif _bonus_target.is_expired():
			_bonus_target.resolve_miss()
			_bonus_target = null
			_bonus_target_next_t = _bonus_target_interval()
		return
	_bonus_target_next_t -= delta
	if _bonus_target_next_t <= 0.0:
		_spawn_bonus_target()

## Late-Game Screen Clutter (.todo.md) - both interval ends shrink toward
## the _LATE consts as spawner.drop_progress() climbs (level index in Level
## Mode, run_speed ramp in endless - the same curve Falling Drops use).
func _bonus_target_interval() -> float:
	var t: float = spawner.drop_progress()
	return randf_range(lerpf(BONUS_TARGET_INTERVAL_MIN, BONUS_TARGET_INTERVAL_MIN_LATE, t), lerpf(BONUS_TARGET_INTERVAL_MAX, BONUS_TARGET_INTERVAL_MAX_LATE, t))

## Picks a spot in the screen margins outside the lane band (whichever side
## has room, so it never sits on top of a dodge lane) and well clear of the
## top HUD band / bottom MENU-button band.
func _spawn_bonus_target() -> void:
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	var left_room: float = spawner.lane_xs[0] - 40.0
	var right_room: float = vp_size.x - 40.0 - spawner.lane_xs[spawner.lane_xs.size() - 1]
	var x: float
	if left_room >= 60.0 and (right_room < 60.0 or randf() < 0.5):
		x = randf_range(40.0, spawner.lane_xs[0] - 30.0)
	elif right_room >= 60.0:
		x = randf_range(spawner.lane_xs[spawner.lane_xs.size() - 1] + 30.0, vp_size.x - 40.0)
	else:
		return # no margin room on either side this frame (very narrow viewport)
	var y: float = randf_range(160.0, vp_size.y - 180.0)

	_bonus_target = BonusTarget.new()
	_bonus_target.window = BONUS_TARGET_WINDOW
	_bonus_target.position = Vector2(x, y)
	world.add_child(_bonus_target)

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
		# Hidden synergy (.todo.md Mode Stacking) - a shield block "cleanses"
		# an active Stinky Mode too, not just the hit that triggered it.
		if _stinky_active:
			_hit_streak = 0
			_exit_stinky_mode()
		# Hyperfocus (.todo.md Mode Stacking) - a block landing during an
		# already-high combo earns tunnel vision on top of the normal pop.
		if combo >= HYPERFOCUS_COMBO_THRESHOLD:
			_activate_hyperfocus()
		return true
	return false

func _activate_hyperfocus() -> void:
	_hyperfocus_t = HYPERFOCUS_DURATION
	SFX.play_hyperfocus_enter()

## Reactive runner appearance (.todo.md Fresh Ideas) - continuous 0..1 read
## of how far banked lifetime total_collected has climbed Generators.LIST's
## cost ladder (log-scale, since those costs grow exponentially), rather
## than a discrete skin-tier lookup.
func _runner_power_tier() -> float:
	if total_collected <= 0.0:
		return 0.0
	var top_cost: float = Generators.LIST[Generators.LIST.size() - 1].base_cost
	return clampf(log(total_collected + 1.0) / log(top_cost), 0.0, 1.0)

func _total_rate() -> float:
	var rate: float = 0.0
	for i in range(Generators.LIST.size()):
		var def: Dictionary = Generators.LIST[i]
		var count: int = int(owned.get(def.id, 0))
		rate += count * def.rate
	rate *= (1.0 + float(grindset_tokens) * GRINDSET_RATE_BONUS)
	return rate

## One shared currency everywhere - Level Mode used to route pickups into a
## separate per-level "themed currency" that only cashed into `aura` when
## the level ended, which read as Aura being frozen/broken the whole level.
## Every mode now pays straight into real `aura`, live, exactly like endless
## mode - the only thing that varies per level is flavor (resource_color).
func _award_aura(amount: float, burst_pos: Vector2, burst_color: Color) -> void:
	aura += amount
	total_collected += amount
	combo += 1
	_time_since_last_pickup = 0.0
	_last_hit_kind = "" # Reactive commentary (.todo.md) - a recovery breaks the same-hazard-twice streak
	if combo > best_combo:
		best_combo = combo

	SFX.play_pickup()
	spawn_burst(burst_pos, burst_color, 10)

	if _hit_streak > 0:
		_hit_streak = 0
		if _stinky_active:
			_exit_stinky_mode()

	# Alpha Overflow (Endgame chaos ceiling, .todo.md) removes this guard -
	# without it, the meter is frozen while Alpha Life is already active so
	# it can never re-trigger mid-run; with it owned, hitting 1.0 again just
	# re-runs _activate_alpha_life(), which refreshes the timer in place.
	if not is_alpha_life or alpha_overflow_owned:
		alpha_meter = clampf(alpha_meter + alpha_meter_per_award(), 0.0, 1.0)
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

func _on_pickup_collected(amount: float, was_pulled: bool) -> void:
	if level_id != "" and not level_active:
		return
	level_pickups_collected += 1
	if level_def.has("decoy_chance"):
		# Level 8: goal is real pickups told apart from decoy NPCs, not a
		# generic collected-amount tally.
		level_counter += 1
	var golden_active: bool = _golden_touch_t > 0.0
	var final_amount: float = amount * (3.0 if golden_active else 1.0)
	# Hidden synergy (.todo.md Mode Stacking) - a pickup pulled in by Aura
	# Magnet while Golden Touch is also active pays a little extra on top of
	# the normal 3x. Undocumented anywhere in the UI - the toast/floating
	# text below stay the same either way.
	var magnet_golden_synergy: bool = was_pulled and golden_active
	if magnet_golden_synergy:
		final_amount *= 1.5
	_award_aura(final_amount, runner.global_position, Color(1.0, 0.85, 0.1))
	if magnet_golden_synergy:
		combo += 1 # extra tick on top of _award_aura()'s own +1
		SFX.play_pickup_synergy()
	spawn_floating_text(Phrases.random_combo(), runner.global_position + Vector2(0, -100), Color(1, 0.9, 0.2))

func _on_runner_tapped(screen_pos: Vector2) -> void:
	if level_id != "" and not level_active:
		return
	level_manual_taps += 1 # Endgame chaos ceiling (.todo.md) - every raw tap counts, see level12_afk_clear
	if _bonus_target != null and not _bonus_target.resolved and screen_pos.distance_to(_bonus_target.global_position) <= BONUS_TARGET_RADIUS:
		_bonus_target.resolve_hit()
		_bonus_target = null
		_bonus_target_next_t = _bonus_target_interval()
		_award_aura(BONUS_TARGET_REWARD, screen_pos, Color(0.3, 1.0, 0.9))
		SFX.play_bonus_target_hit()
		spawn_floating_text("+BONUS", screen_pos + Vector2(0, -30), Color(0.3, 1.0, 0.9))
		return # handled as a Bonus Target hit, not a tap-bonus
	if spawner.try_tap_crate(screen_pos):
		return # handled as a Mystery Crate opening (see _on_crate_opened), not a tap-bonus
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
	_award_aura(tap_bonus(), screen_pos, Color(1.0, 0.65, 0.95))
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
	_register_hit_streak()
	_register_reactive_hit("missile")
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
	_register_hit_streak()
	_register_reactive_hit("obstacle")
	FailFeedback.trigger(self)

	if level_id != "":
		level_fails += 1
		var fail_limit: int = level_def.get("fail_limit", -1)
		if fail_limit >= 0 and level_fails > fail_limit:
			_end_level(false)

## Reactive commentary (.todo.md Fresh Ideas) - "DIED TO THE SAME THING
## TWICE": fires when the same hazard kind lands two hits in a row with no
## successful pickup/tap-bonus in between (_award_aura() clears
## _last_hit_kind on any collect, so a recovery in between resets it).
func _register_reactive_hit(kind: String) -> void:
	_crate_streak = 0
	if _last_hit_kind == kind:
		spawn_toast("DIED TO THE SAME THING TWICE", Color(1.0, 0.4, 0.3))
	_last_hit_kind = kind

## Stinky Mode (.todo.md) - three unlucky hits in a row with no successful
## pickup between them earns a held punishment state, symmetric with Alpha
## Life's "you've earned a mode" structure but the other direction. Reset to
## 0 happens in _award_aura() below, the one choke point every successful
## pickup/tap-bonus/intercept already funnels through.
func _register_hit_streak() -> void:
	_hit_streak += 1
	if _hit_streak >= STINKY_HIT_THRESHOLD and not _stinky_active:
		_enter_stinky_mode()

func _enter_stinky_mode() -> void:
	_stinky_active = true
	runner.set_stinky(true)
	SFX.play_stinky_enter()
	SFX.play_stinky_loop()
	screen_shake(12.0, 0.25)
	spawn_slam(Phrases.random_stinky(), Color(0.7, 0.65, 0.25))

func _exit_stinky_mode() -> void:
	_stinky_active = false
	runner.set_stinky(false)
	SFX.play_stinky_exit()
	SFX.stop_stinky_loop()
	# Snap the held rect off immediately rather than waiting a frame for
	# _process's driver line above - flash_edges() below fades edge_rect
	# (the shared per-hit pulse rect) instead, for a graceful exit visual.
	var stinky_mat: ShaderMaterial = stinky_edge_rect.material
	stinky_mat.set_shader_parameter("intensity", 0.0)
	flash_edges(STINKY_TINT, 0.6)
	spawn_toast("STINKY MODE CLEARED", Color(0.7, 0.85, 0.4))

func _activate_alpha_life() -> void:
	is_alpha_life = true
	_alpha_life_t = alpha_life_duration()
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
	if is_overclocked_rizz:
		# Parent/child relationship is the whole point (.todo.md) - it cannot
		# outlast Alpha Life, so the parent ending force-clears it directly
		# rather than running its own independent timer.
		_deactivate_overclocked_rizz()

## Overclocked Rizz (.todo.md Mode Stacking) - see _build_rizz_button()'s
## doc comment for the visibility gating; this function re-validates the
## same conditions so a stale/late button press can't bypass them.
func _activate_overclocked_rizz() -> void:
	if not is_alpha_life or is_overclocked_rizz:
		return
	if not cleared_levels.get("rizz_check", false):
		return
	is_overclocked_rizz = true
	_overclocked_rizz_trigger_count += 1
	runner.set_overclocked_rizz(true)
	SFX.play_overclocked_rizz_activate()
	SFX.play_overclocked_rizz_loop()
	screen_shake(10.0, 0.2)
	spawn_slam("OVERCLOCKED RIZZ", Color(1.0, 0.2, 0.75))

func _deactivate_overclocked_rizz() -> void:
	is_overclocked_rizz = false
	runner.set_overclocked_rizz(false)
	SFX.stop_overclocked_rizz_loop()

## Bounces the Overclock Rizz button around the screen DVD-logo-style
## whenever it's up (deliberately annoying - see the state block near
## is_overclocked_rizz's declaration) instead of sitting still. Picks a
## fresh random heading and snaps back to its default corner the moment it
## becomes visible again, so it never starts a new Alpha Life window
## wherever it happened to end the last one.
func _update_rizz_button(delta: float) -> void:
	var should_show: bool = is_alpha_life and not is_overclocked_rizz and cleared_levels.get("rizz_check", false)
	if should_show and not _rizz_button_active:
		_rizz_button_active = true
		_rizz_button.position = Vector2(_vp_size.x - RIZZ_BUTTON_SIZE.x - 20.0, 64.0)
		var angle: float = randf_range(0.0, TAU)
		_rizz_button_vel = Vector2(cos(angle), sin(angle)) * RIZZ_BUTTON_SPEED
	elif not should_show:
		_rizz_button_active = false
	_rizz_button.visible = should_show

	if not _rizz_button_active:
		return
	_rizz_button.position += _rizz_button_vel * delta
	var min_x := 10.0
	var max_x: float = _vp_size.x - RIZZ_BUTTON_SIZE.x - 10.0
	var min_y := 100.0 # stays clear of the top HUD band
	var max_y: float = _vp_size.y - 120.0 # stays clear of the SHOP/MENU row
	if _rizz_button.position.x < min_x:
		_rizz_button.position.x = min_x
		_rizz_button_vel.x = absf(_rizz_button_vel.x)
	elif _rizz_button.position.x > max_x:
		_rizz_button.position.x = max_x
		_rizz_button_vel.x = -absf(_rizz_button_vel.x)
	if _rizz_button.position.y < min_y:
		_rizz_button.position.y = min_y
		_rizz_button_vel.y = absf(_rizz_button_vel.y)
	elif _rizz_button.position.y > max_y:
		_rizz_button.position.y = max_y
		_rizz_button_vel.y = -absf(_rizz_button_vel.y)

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
	# Per-level currency name/icon (.todo.md-requested UI flavor, no
	# functional change - still the same shared `aura`, see _award_aura()).
	hud.set_currency(level_def.resource_name.to_upper(), level_def.currency_icon)
	level_counter = 0.0
	level_fails = 0
	level_pickups_spawned = 0
	level_pickups_collected = 0
	level_manual_taps = 0
	_rizz_active = false
	_rizz_taps_done = 0
	_rizz_target_taps = 0
	_rizz_window_t = 0.0
	if level_def.has("rizz_taps"):
		_rizz_next_t = randf_range(level_def.rizz_interval_min, level_def.rizz_interval_max)
	_grindset_spike_t = 0.0
	if level_def.has("slow_duration"):
		_base_run_speed = RUN_SPEED_START * 0.55
	_pattern_active = false
	_prev_lane = runner.lane
	_prev_jumping = false
	if level_def.has("pattern_len_min"):
		_pattern_next_t = PATTERN_GAP
		pattern_prompt.hide_prompt()
	_glitch_active = false
	if level_def.has("glitch_interval"):
		_glitch_t = level_def.glitch_interval * 0.5 # first glitch comes sooner
		runner.set_controls_reversed(false)
		spawner.glitch_density_mult = 1.0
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

## Raw progress toward this level's goal, 0-1 - shared by _level_goal_text()
## below and hud.gd's bottom-of-screen progress bar so the ratio math for
## each goal_type is only written once.
func _level_progress_ratio() -> float:
	match level_def.goal_type:
		"survive":
			return clampf(level_elapsed / level_def.goal_value, 0.0, 1.0)
		"distance":
			return clampf(distance / level_def.goal_value, 0.0, 1.0)
		"count", "boss":
			return clampf(level_counter / level_def.goal_value, 0.0, 1.0)
		"retain_ratio":
			return 1.0 if level_pickups_spawned == 0 else clampf(float(level_pickups_collected) / float(level_pickups_spawned), 0.0, 1.0)
	return 0.0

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
			var ratio: float = _level_progress_ratio()
			return "RETAINING %d%% (need %d%%)  (%ds left)" % [int(ratio * 100.0), int(level_def.goal_value * 100.0), time_left]
	return ""

func _end_level(won: bool) -> void:
	if not level_active:
		return
	level_active = false
	Music.stop_gameplay()
	if is_alpha_life:
		_deactivate_alpha_life()
	if _stinky_active:
		_stinky_active = false
		runner.set_stinky(false)
		SFX.stop_stinky_loop()
		var stinky_mat: ShaderMaterial = stinky_edge_rect.material
		stinky_mat.set_shader_parameter("intensity", 0.0)
	if pattern_prompt != null:
		pattern_prompt.hide_prompt()
	if _bonus_target != null:
		if is_instance_valid(_bonus_target):
			_bonus_target.queue_free()
		_bonus_target = null
	if not _runner_clones.is_empty():
		_clear_runner_clones()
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
			# Endgame chaos ceiling (.todo.md) stretch achievement - rewards
			# leaning on a maxed automation kit over manual reflexes, not just
			# clearing the level at all (that's level12_clear above).
			if level_manual_taps <= LEVEL12_AFK_TAP_THRESHOLD and not unlocked_achievements.get("level12_afk_clear", false):
				unlocked_achievements["level12_afk_clear"] = true
				SFX.play_achievement()
				spawn_toast("ACHIEVEMENT: " + Achievements.get_level_desc("level12_afk_clear"), Color(0.6, 0.8, 1.0))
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
	_snapshot_session()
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
	aura += 5.0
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
		# Hidden synergy (.todo.md Mode Stacking) - back-to-back good drops
		# compound instead of the second roll just refreshing the first.
		# Toast text stays identical either way, undocumented on purpose.
		_goy_boost_stacks = (_goy_boost_stacks + 1) if _goy_boost_t > 0.0 else 1
		_goy_boost_t += 30.0
		spawn_toast("GOOD DROP: NPC GOY +1 TIER (30s)", Color(0.5, 1.0, 0.6))
	elif randf() < 0.5:
		_overclock_t = maxf(_overclock_t, PowerUps.OVERCLOCK_SHIFT.duration)
		spawn_toast("GOOD DROP: FREE OVERCLOCK SHIFT", Color(0.5, 1.0, 0.6))
	else:
		_golden_touch_t = maxf(_golden_touch_t, PowerUps.GOLDEN_TOUCH.duration)
		spawn_toast("GOOD DROP: FREE GOLDEN TOUCH", Color(0.5, 1.0, 0.6))

## Mystery Crates (.todo.md More on-screen interactive chaos) - always a
## reward, no bad outcome. Every roll gets the same big confetti/slam
## treatment so a "boring" roll still feels good on its own; the 30% branch
## just layers a real bonus on top of that.
func _on_crate_opened(world_pos: Vector2) -> void:
	if level_id != "" and not level_active:
		return
	# Reactive commentary (.todo.md Fresh Ideas) - "3 MYSTERY CRATES IN A
	# ROW": counts crates opened with no fail in between (_register_reactive_
	# hit() above zeroes this the moment a hit lands), re-fires every further
	# multiple of 3 rather than just once.
	_crate_streak += 1
	if _crate_streak % 3 == 0:
		spawn_toast("%d MYSTERY CRATES IN A ROW" % _crate_streak, Color(0.72, 0.35, 1.0))
	var roll: float = randf()
	if roll < 0.15:
		var bonus: float = maxf(20.0, total_collected * 0.02)
		_award_aura(bonus, world_pos, Color(0.72, 0.35, 1.0))
		spawn_toast("MYSTERY CRATE: +%s AURA" % NumberFormat.compact(bonus), Color(0.72, 0.35, 1.0))
	elif roll < 0.3:
		if randf() < 0.5:
			_overclock_t = maxf(_overclock_t, PowerUps.OVERCLOCK_SHIFT.duration)
			spawn_toast("MYSTERY CRATE: FREE OVERCLOCK SHIFT", Color(0.72, 0.35, 1.0))
		else:
			_golden_touch_t = maxf(_golden_touch_t, PowerUps.GOLDEN_TOUCH.duration)
			spawn_toast("MYSTERY CRATE: FREE GOLDEN TOUCH", Color(0.72, 0.35, 1.0))
	else:
		_award_aura(5.0, world_pos, Color(0.72, 0.35, 1.0))
	SFX.play_crate_open()
	screen_shake(14.0, 0.25)
	spawn_burst(world_pos, Color(0.72, 0.35, 1.0), 26)
	spawn_slam(Phrases.random_combo(), Color(0.72, 0.35, 1.0))

## Near-miss callouts (.todo.md More on-screen interactive chaos) - fires on
## a clean dodge with tight timing (see Spawner._resolve()/Runner.jump_progress()).
## No penalty either way, purely a tension beat.
func _on_near_miss(world_pos: Vector2) -> void:
	if level_id != "" and not level_active:
		return
	spawn_floating_text("NEAR MISS", world_pos + Vector2(0, -60), Color(1.0, 0.9, 0.3))
	screen_shake(6.0, 0.12)
	SFX.play_near_miss()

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
		pattern_prompt.update_timer(maxf(_pattern_window_t, 0.0), PATTERN_WINDOW)
		if runner.lane != _prev_lane:
			_check_pattern_input("right" if runner.lane > _prev_lane else "left")
		if runner.is_jumping and not _prev_jumping:
			_check_pattern_input("jump")
		if _pattern_active and _pattern_window_t <= 0.0:
			_end_pattern(false)
	_prev_lane = runner.lane
	_prev_jumping = runner.is_jumping

func _start_pattern() -> void:
	_pattern_active = true
	_pattern_index = 0
	var length: int = randi_range(int(level_def.pattern_len_min), int(level_def.pattern_len_max))
	var options: Array = ["left", "right", "jump"]
	_pattern_sequence.clear()
	for i in range(length):
		_pattern_sequence.append(options[randi() % options.size()])
	# Persistent icon-row + countdown (pattern_prompt.gd) replaced the old
	# BigSlam text callout here - that faded out in under a second while the
	# player still had ~4s left to react, which read as "too easy to miss."
	pattern_prompt.show_pattern(_pattern_sequence, PATTERN_WINDOW)
	SFX.play_rizz_check()
	_pattern_window_t = PATTERN_WINDOW

func _check_pattern_input(action: String) -> void:
	if not _pattern_active:
		return
	if action == _pattern_sequence[_pattern_index]:
		_pattern_index += 1
		spawn_floating_text(PATTERN_ICONS[action], runner.global_position + Vector2(0, -120), Color(0.95, 0.3, 0.75))
		pattern_prompt.mark_progress(_pattern_index)
		if _pattern_index >= _pattern_sequence.size():
			_end_pattern(true)
	else:
		_end_pattern(false)

func _end_pattern(success: bool) -> void:
	_pattern_active = false
	pattern_prompt.resolve(success)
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
	# Reversed controls alone were just an inconvenience with nothing backing
	# it up - a real density spike during the window makes misreading a lane
	# call under reversed input an actual, punishable mistake (fail_limit is
	# no longer -1 for this level, so it can now cost you the level).
	spawner.glitch_density_mult = 0.5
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
	spawner.glitch_density_mult = 1.0
	if level_background:
		level_background.pulse()
	spawn_toast("CONTROLS RESTORED", Color(0.3, 1.0, 0.8))

## Spends real `aura` to soften a spike - real stakes now that Level 5 shares
## the same bank as every other level instead of a disposable per-level pool.
func _trigger_ramp_spike() -> void:
	var mitigated: bool = aura >= GRINDSET_SPIKE_COST
	if mitigated:
		aura -= GRINDSET_SPIKE_COST
		_base_run_speed = clampf(_base_run_speed + GRINDSET_SPIKE_SOFT, RUN_SPEED_START, RUN_SPEED_MAX)
		spawn_toast("SPENT %d AURA - SPIKE SOFTENED" % int(GRINDSET_SPIKE_COST), Color(0.9, 0.75, 0.2))
		SFX.play_buy()
	else:
		_base_run_speed = clampf(_base_run_speed + GRINDSET_SPIKE_HARD, RUN_SPEED_START, RUN_SPEED_MAX)
		spawn_toast("NOT ENOUGH AURA - SPIKE HITS HARD", Color(1.0, 0.3, 0.3))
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

## Prestige/Rebirth loop (.todo.md Fresh Ideas) - "unlocking shop tiers past
## Mewing Monk's cost" resolved: Generators.LIST entries can carry an
## optional prestige_requires (Grindset Tokens needed) - 0/absent for every
## pre-existing tier, so this is opt-in per entry rather than a blanket
## change to the whole generator economy.
func is_generator_unlocked(index: int) -> bool:
	var def: Dictionary = Generators.LIST[index]
	return grindset_tokens >= int(def.get("prestige_requires", 0))

func generator_lock_hint(index: int) -> String:
	var def: Dictionary = Generators.LIST[index]
	var need: int = int(def.get("prestige_requires", 0))
	return "requires %d Grindset Token%s" % [need, "" if need == 1 else "s"]

func can_afford(index: int) -> bool:
	var def: Dictionary = Generators.LIST[index]
	var count: int = int(owned.get(def.id, 0))
	return is_generator_unlocked(index) and aura >= Generators.cost_for(index, count)

func buy_generator(index: int) -> void:
	var def: Dictionary = Generators.LIST[index]
	if not is_generator_unlocked(index):
		return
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

## Crazy Power-ups (.todo.md) generalized this from a hardcoded overclock_
## shift/golden_touch ternary once a 3rd and 4th consumable id showed up.
func _consumable_def(id: String) -> Dictionary:
	for def in PowerUps.LIST:
		if def.id == id:
			return def
	return {}

func can_afford_consumable(id: String) -> bool:
	var def: Dictionary = _consumable_def(id)
	return not def.is_empty() and aura >= def.cost

## Re-buyable - activating again while already active just refreshes the timer.
func activate_consumable(id: String) -> void:
	var def: Dictionary = _consumable_def(id)
	if def.is_empty() or not is_consumable_unlocked(id) or not can_afford_consumable(id):
		return
	aura -= def.cost
	match id:
		"overclock_shift":
			_overclock_t = def.duration
			spawn_toast("OVERCLOCK SHIFT ACTIVATED", Color(1.0, 0.6, 0.15))
		"golden_touch":
			_golden_touch_t = def.duration
			spawn_toast("GOLDEN TOUCH ACTIVATED", Color(1.0, 0.85, 0.15))
		"five_lane_expansion":
			_five_lane_t = def.duration
			spawn_toast("5-LANE EXPANSION ACTIVATED", Color(0.4, 0.75, 1.0))
		"runner_clones":
			_runner_clones_t = def.duration
			spawn_toast("RUNNER CLONES ACTIVATED", Color(0.7, 0.55, 1.0))
		"feral_mode":
			_feral_mode_t = def.duration
			spawn_toast("FERAL MODE - GO OFF", Color(1.0, 0.15, 0.15))
	shop.refresh()
	SFX.play_buy()

func get_consumable_remaining(id: String) -> float:
	match id:
		"overclock_shift":
			return _overclock_t
		"golden_touch":
			return _golden_touch_t
		"five_lane_expansion":
			return _five_lane_t
		"runner_clones":
			return _runner_clones_t
		"feral_mode":
			return _feral_mode_t
	return 0.0

## Feral Mode (.todo.md "More modes to build toward") is the one consumable
## gated behind more than Aura - locked until Overclocked Rizz has been
## triggered FERAL_MODE_RIZZ_UNLOCK_COUNT times this session. Every other
## consumable is unlocked from the start (true).
func is_consumable_unlocked(id: String) -> bool:
	if id == "feral_mode":
		return _overclocked_rizz_trigger_count >= FERAL_MODE_RIZZ_UNLOCK_COUNT
	return true

func consumable_lock_hint(id: String) -> String:
	if id == "feral_mode":
		var remaining: int = maxi(0, FERAL_MODE_RIZZ_UNLOCK_COUNT - _overclocked_rizz_trigger_count)
		return "trigger Overclock Rizz %d more time%s" % [remaining, "" if remaining == 1 else "s"]
	return "locked"

func combo_shield_status_ready() -> bool:
	return _combo_shield_ready

## Endgame chaos ceiling (.todo.md) - Alpha Battery/Generator/Overflow.
## Effective values Alpha Life actually runs on, derived from owned upgrade
## counts rather than the flat consts directly - every other call site
## (HUD display, _activate_alpha_life(), _award_aura()'s meter charge) reads
## through these two instead of ALPHA_LIFE_DURATION/ALPHA_METER_PER_AWARD.
func alpha_life_duration() -> float:
	return ALPHA_LIFE_DURATION + float(alpha_battery_owned) * ALPHA_BATTERY_BONUS_PER_LEVEL

func alpha_meter_per_award() -> float:
	return ALPHA_METER_PER_AWARD + float(alpha_generator_owned) * ALPHA_GENERATOR_METER_PER_LEVEL

func alpha_battery_cost() -> float:
	return ALPHA_BATTERY_BASE_COST * pow(ALPHA_BATTERY_GROWTH, alpha_battery_owned)

func can_afford_alpha_battery() -> bool:
	return aura >= alpha_battery_cost()

func buy_alpha_battery() -> void:
	if not can_afford_alpha_battery():
		return
	aura -= alpha_battery_cost()
	alpha_battery_owned += 1
	shop.refresh()
	SFX.play_buy()
	spawn_toast("ALPHA BATTERY LV.%d (%.0fs)" % [alpha_battery_owned, alpha_life_duration()], Color(1.0, 0.85, 0.2))

func alpha_generator_cost() -> float:
	return ALPHA_GENERATOR_BASE_COST * pow(ALPHA_GENERATOR_GROWTH, alpha_generator_owned)

func can_afford_alpha_generator() -> bool:
	return aura >= alpha_generator_cost()

func buy_alpha_generator() -> void:
	if not can_afford_alpha_generator():
		return
	aura -= alpha_generator_cost()
	alpha_generator_owned += 1
	shop.refresh()
	SFX.play_buy()
	spawn_toast("ALPHA GENERATOR LV.%d" % alpha_generator_owned, Color(1.0, 0.85, 0.2))

## Capstone - gated on owning a minimum level of BOTH upgrades above, not
## just Aura, so it reads as an unlock moment rather than another line item.
func alpha_overflow_unlocked() -> bool:
	return alpha_battery_owned >= ALPHA_OVERFLOW_MIN_LEVEL and alpha_generator_owned >= ALPHA_OVERFLOW_MIN_LEVEL

func can_afford_alpha_overflow() -> bool:
	return not alpha_overflow_owned and alpha_overflow_unlocked() and aura >= ALPHA_OVERFLOW_COST

func buy_alpha_overflow() -> void:
	if not can_afford_alpha_overflow():
		return
	aura -= ALPHA_OVERFLOW_COST
	alpha_overflow_owned = true
	shop.refresh()
	SFX.play_achievement()
	spawn_slam("ALPHA OVERFLOW", Color(1.0, 0.85, 0.2))
	spawn_toast("ALPHA LIFE CAN NOW CHAIN FOREVER", Color(1.0, 0.85, 0.2))

## More cookie-clicker depth (.todo.md) - Click Multiplier, the tap-the-
## runner "clicker" half's own permanent progression line.
func tap_bonus() -> float:
	return TAP_BONUS + float(click_mult_owned) * CLICK_MULT_BONUS_PER_LEVEL

func click_mult_cost() -> float:
	return CLICK_MULT_BASE_COST * pow(CLICK_MULT_GROWTH, click_mult_owned)

func can_afford_click_mult() -> bool:
	return aura >= click_mult_cost()

func buy_click_mult() -> void:
	if not can_afford_click_mult():
		return
	aura -= click_mult_cost()
	click_mult_owned += 1
	shop.refresh()
	SFX.play_buy()
	spawn_toast("CLICK MULTIPLIER LV.%d (+%.2f/tap)" % [click_mult_owned, tap_bonus()], Color(1.0, 0.65, 0.95))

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
	_goy_boost_stacks = 0
	_hit_streak = 0
	_hyperfocus_t = 0.0
	_feral_mode_t = 0.0
	spawner.feral_mode_active = false
	_overclocked_rizz_trigger_count = 0
	if _five_lane_t > 0.0:
		_five_lane_t = 0.0
		_deactivate_five_lane()
	if not _runner_clones.is_empty():
		_runner_clones_t = 0.0
		_clear_runner_clones()
	alpha_battery_owned = 0
	alpha_generator_owned = 0
	alpha_overflow_owned = false
	click_mult_owned = 0
	if is_overclocked_rizz:
		_deactivate_overclocked_rizz()
	if _stinky_active:
		_exit_stinky_mode()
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

## How many timed/passive chaos systems are simultaneously active right now
## (.todo.md Mode Stacking's "N systems at once" achievement) - built once so
## the Fresh Ideas "Brainrot meter" HUD gauge idea can read from the exact
## same count later instead of duplicating this list.
func _active_chaos_system_count() -> int:
	var count: int = 0
	if is_alpha_life:
		count += 1
	if is_overclocked_rizz:
		count += 1
	if _overclock_t > 0.0:
		count += 1
	if _golden_touch_t > 0.0:
		count += 1
	if _goy_boost_t > 0.0:
		count += 1
	if combo_shield_owned and _combo_shield_ready:
		count += 1
	if int(owned_defenders.get("npc_goy", 0)) >= 2:
		count += 1
	return count

func _check_achievements() -> void:
	var owned_total: int = 0
	for key in owned.keys():
		owned_total += int(owned[key])

	var stats: Dictionary = {
		"total_collected": total_collected,
		"total_fails": total_fails,
		"generators_owned": owned_total,
		"best_combo": best_combo,
		"active_chaos_systems": _active_chaos_system_count(),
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

## Disk persistence (.todo.md Core UX) - the only things that survive
## quitting and relaunching the app are which levels have been cleared and
## banked Grindset Tokens; everything else is already declared at its
## correct zero/empty default above. Aura/owned Generators/Defenders/
## Power-ups/achievements DO survive individual level transitions within one
## sitting though - see _restore_session() below, a separate in-memory-only
## layer on top of this.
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

## Campaign-session carryover - restores the snapshot the previous Main.tscn
## instance stashed in GameState.session_snapshot right before handing off
## to LevelSelect.tscn (_on_result_continue() below), if any. Empty snapshot
## (fresh from the title screen, or first launch this session) leaves
## everything at its declared zero/empty default, same as before this
## existed. Mirrors the old pre-session-only-progress _load() shape,
## including always resetting _combo_shield_ready to true and respawning
## DefenderCompanion nodes for any restored owned_defenders.
func _restore_session() -> void:
	if not GameState.has_session():
		return
	var data: Dictionary = GameState.session_snapshot
	aura = data.get("aura", 0.0)
	total_collected = data.get("total_collected", 0.0)
	total_fails = data.get("total_fails", 0.0)
	best_combo = int(data.get("best_combo", 0))
	owned = data.get("owned", {})
	unlocked_achievements = data.get("unlocked_achievements", {})
	owned_defenders = data.get("owned_defenders", {})
	defender_tier = data.get("defender_tier", {})
	magnet_tier = int(data.get("magnet_tier", 0))
	combo_shield_owned = data.get("combo_shield_owned", false)
	alpha_battery_owned = int(data.get("alpha_battery_owned", 0))
	alpha_generator_owned = int(data.get("alpha_generator_owned", 0))
	alpha_overflow_owned = data.get("alpha_overflow_owned", false)
	click_mult_owned = int(data.get("click_mult_owned", 0))
	_overclocked_rizz_trigger_count = int(data.get("overclocked_rizz_trigger_count", 0))
	_combo_shield_ready = true
	for i in range(Defenders.LIST.size()):
		var def: Dictionary = Defenders.LIST[i]
		var count: int = int(owned_defenders.get(def.id, 0))
		for _n in range(count):
			_spawn_defender_companion(i)
	shop.refresh()

## Stashes the full run-state before handing off to LevelSelect.tscn, so
## picking the next level (or endless, via LevelSelect's own button) carries
## everything over via _restore_session() above - only reaching
## TitleScreen.tscn clears it (GameState.clear_session()).
func _snapshot_session() -> void:
	GameState.save_session({
		"aura": aura,
		"total_collected": total_collected,
		"total_fails": total_fails,
		"best_combo": best_combo,
		"owned": owned,
		"unlocked_achievements": unlocked_achievements,
		"owned_defenders": owned_defenders,
		"defender_tier": defender_tier,
		"magnet_tier": magnet_tier,
		"combo_shield_owned": combo_shield_owned,
		"alpha_battery_owned": alpha_battery_owned,
		"alpha_generator_owned": alpha_generator_owned,
		"alpha_overflow_owned": alpha_overflow_owned,
		"click_mult_owned": click_mult_owned,
		"overclocked_rizz_trigger_count": _overclocked_rizz_trigger_count,
	})
