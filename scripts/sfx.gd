class_name SFX

## Every sound in this game is synthesized as raw PCM at runtime - there are
## no bundled audio files, so there's no risk of ripped meme/song clips ever
## ending up in this repo. Clips are generated once and cached by key;
## playback round-robins a small pool of AudioStreamPlayer nodes parented
## directly under the SceneTree root so call sites don't need a Node of
## their own to play from.

const MIX_RATE := 22050
const POOL_SIZE := 8

static var _cache: Dictionary = {}
static var _pool: Array = []
static var _pool_index: int = 0
static var _alpha_player: AudioStreamPlayer = null

static func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root

static func _get_player() -> AudioStreamPlayer:
	Settings.ensure_buses()
	if _pool.size() < POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		_root().add_child(p)
		_pool.append(p)
		return p
	var p: AudioStreamPlayer = _pool[_pool_index]
	_pool_index = (_pool_index + 1) % POOL_SIZE
	return p

# notes: Array of [freq_start, freq_end, duration_sec, wave, volume]
static func _build(key: String, notes: Array) -> AudioStreamWAV:
	if _cache.has(key):
		return _cache[key]
	var wav := synthesize(notes)
	_cache[key] = wav
	return wav

## Shared synth engine, also used by music.gd for looping background tracks -
## same note-tuple format as _build() above, just exposed publicly and with
## an optional seamless loop flag instead of always being cached by key.
## bit_depth: below 16, samples are quantized to fewer bits after synthesis
## for a crunchier/distorted "bitcrushed" timbre - used by music.gd's
## drum/drop layers to read as hard/hyper rather than clean chiptune.
static func synthesize(notes: Array, loop: bool = false, bit_depth: int = 16) -> AudioStreamWAV:
	var total_samples: int = 0
	for n in notes:
		total_samples += int(n[2] * MIX_RATE)

	var bytes := PackedByteArray()
	bytes.resize(total_samples * 2)

	var crush_levels: float = pow(2.0, bit_depth - 1)

	var offset: int = 0
	for n in notes:
		var freq_start: float = n[0]
		var freq_end: float = n[1]
		var duration: float = n[2]
		var wave: String = n[3]
		var volume: float = n[4]
		var sample_count: int = int(duration * MIX_RATE)
		var phase: float = 0.0
		var phase2: float = 0.0
		for i in range(sample_count):
			var t: float = float(i) / float(maxi(sample_count - 1, 1))
			var freq: float = lerpf(freq_start, freq_end, t)
			phase += freq / float(MIX_RATE)
			var raw: float
			match wave:
				"square":
					raw = 1.0 if fmod(phase, 1.0) < 0.5 else -1.0
				"saw":
					raw = fmod(phase, 1.0) * 2.0 - 1.0
				"noise":
					raw = randf_range(-1.0, 1.0)
				"silence":
					raw = 0.0
				"bell":
					# Two close detuned sines summed for a beating/ringing
					# metallic quality (e.g. play_metal_pipe()'s clang).
					phase2 += (freq * 1.0056) / float(MIX_RATE)
					raw = (sin(phase * TAU) + sin(phase2 * TAU)) * 0.5
				_:
					raw = sin(phase * TAU)
			# quick in/out fade so segments never click at their edges
			var fade: float = clampf(minf(t, 1.0 - t) * 12.0, 0.0, 1.0)
			var sample: float = clampf(raw * volume * fade, -1.0, 1.0)
			if bit_depth < 16:
				sample = roundf(sample * crush_levels) / crush_levels
			bytes.encode_s16(offset, int(sample * 32767.0))
			offset += 2

	var wav := AudioStreamWAV.new()
	wav.data = bytes
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = total_samples
	return wav

static func _play(key: String, notes: Array) -> void:
	var player := _get_player()
	player.stream = _build(key, notes)
	player.play()

static func play_pickup() -> void:
	_play("pickup", [[700.0, 1150.0, 0.08, "sine", 0.5]])

static func play_combo_milestone() -> void:
	_play("combo", [
		[660.0, 660.0, 0.07, "square", 0.3],
		[880.0, 880.0, 0.07, "square", 0.32],
		[1175.0, 1175.0, 0.12, "square", 0.38],
	])

static func play_fail() -> void:
	_play("fail", [[160.0, 70.0, 0.25, "saw", 0.55]])

static func play_stinky() -> void:
	# Descending honk/fart comedic sting - noise wave gives it a raspberry
	# buzz instead of a clean tone, played alongside play_fail() on a hit.
	_play("stinky", [
		[220.0, 90.0, 0.12, "noise", 0.35],
		[130.0, 55.0, 0.18, "square", 0.4],
	])

static func play_buy() -> void:
	_play("buy", [
		[500.0, 500.0, 0.06, "sine", 0.35],
		[760.0, 760.0, 0.1, "sine", 0.4],
	])

static func play_achievement() -> void:
	_play("achievement", [
		[523.0, 523.0, 0.09, "sine", 0.4],
		[659.0, 659.0, 0.09, "sine", 0.4],
		[784.0, 784.0, 0.18, "sine", 0.45],
	])

static func play_alpha_activate() -> void:
	_play("alpha_activate", [
		[440.0, 440.0, 0.06, "square", 0.35],
		[660.0, 660.0, 0.06, "square", 0.38],
		[880.0, 880.0, 0.06, "square", 0.4],
		[1320.0, 1320.0, 0.16, "sine", 0.5],
	])

static func play_intercept() -> void:
	_play("intercept", [
		[900.0, 1400.0, 0.05, "square", 0.4],
		[1400.0, 2000.0, 0.08, "sine", 0.45],
	])

static func play_glitch() -> void:
	_play("glitch", [
		[400.0, 900.0, 0.05, "noise", 0.3],
		[900.0, 300.0, 0.05, "square", 0.3],
		[600.0, 1200.0, 0.06, "noise", 0.3],
	])

static func play_rizz_check() -> void:
	_play("rizz_check", [
		[784.0, 784.0, 0.08, "square", 0.4],
		[988.0, 988.0, 0.08, "square", 0.42],
		[1319.0, 1319.0, 0.14, "sine", 0.5],
	])

static func play_ui_toggle() -> void:
	_play("ui_toggle", [[600.0, 900.0, 0.05, "sine", 0.3]])

static func play_beat_tick() -> void:
	_play("beat_tick", [[220.0, 220.0, 0.05, "square", 0.22]])

static func play_level_clear() -> void:
	_play("level_clear", [
		[523.0, 523.0, 0.09, "sine", 0.42],
		[659.0, 659.0, 0.09, "sine", 0.44],
		[784.0, 784.0, 0.09, "sine", 0.46],
		[1046.0, 1046.0, 0.28, "sine", 0.55],
	])

static func play_level_fail() -> void:
	_play("level_fail", [
		[300.0, 220.0, 0.14, "square", 0.4],
		[220.0, 120.0, 0.22, "saw", 0.5],
	])

static func play_boss_down() -> void:
	_play("boss_down", [
		[220.0, 220.0, 0.1, "square", 0.4],
		[330.0, 330.0, 0.1, "square", 0.42],
		[440.0, 440.0, 0.1, "square", 0.44],
		[660.0, 660.0, 0.3, "sine", 0.55],
	])

## Meme-coded stings (see .todo.md "Audio pass 2") - same brainrot payoff as
## Phrases.gd's text pool, all still SFX.synthesize()-style procedural PCM,
## no sampled/ripped audio. Layered alongside existing SFX, not replacements.

static func play_airhorn() -> void:
	# Repeated short square-wave blasts with real silent gaps between them -
	# the classic call-and-response airhorn stab, not a continuous tone.
	_play("airhorn", [
		[440.0, 440.0, 0.14, "square", 0.55],
		[0.0, 0.0, 0.05, "silence", 0.0],
		[440.0, 440.0, 0.14, "square", 0.55],
		[0.0, 0.0, 0.05, "silence", 0.0],
		[440.0, 440.0, 0.22, "square", 0.55],
	])

static func play_vine_boom() -> void:
	# Single very short, very low thump with a fast pitch drop - the classic
	# "vine boom" hit beat for a big-impact moment.
	_play("vine_boom", [[150.0, 35.0, 0.22, "square", 0.65]])

static func play_bruh() -> void:
	# Short descending 2-note "bwuh-womp" blip for a rizz-check/pattern miss.
	_play("bruh", [
		[196.0, 165.0, 0.1, "square", 0.4],
		[147.0, 98.0, 0.16, "square", 0.45],
	])

static func play_emotional_damage() -> void:
	# Fast glitchy pitch-jittering stab, same "noise" approach as play_glitch()
	# but tighter/harsher - for Level 10 GLITCH events or a bad fail.
	_play("emotional_damage", [
		[800.0, 200.0, 0.04, "noise", 0.35],
		[600.0, 1400.0, 0.04, "square", 0.3],
		[300.0, 900.0, 0.04, "noise", 0.35],
		[1200.0, 150.0, 0.08, "square", 0.4],
	])

static func play_metal_pipe() -> void:
	# Two close detuned sine tones (via the "bell" wave) ringing together for
	# a beating/metallic comedic "clang" on missed missiles.
	_play("metal_pipe", [[1800.0, 1750.0, 0.35, "bell", 0.35]])

## Meme-coded stings, round 2 (.todo.md "More meme-coded stings") - same hard
## rule as round 1: every one of these is synthesized PCM, never a sampled/
## ripped clip, even where the sting is "an approximation of X."

static func play_sad_trombone() -> void:
	# Classic descending "womp womp womp" - comedic, not harsh, for a miss
	# that costs nothing (e.g. a Falling Drop good roll left on the ground).
	_play("sad_trombone", [
		[300.0, 260.0, 0.22, "saw", 0.32],
		[260.0, 220.0, 0.22, "saw", 0.32],
		[220.0, 140.0, 0.4, "saw", 0.34],
	])

static func play_sad_violin() -> void:
	# Melancholic descending minor-ish sweep for a mock-tragic (not really
	# punishing) moment - e.g. a Rizz Check whiffed.
	_play("sad_violin", [
		[659.25, 587.33, 0.3, "sine", 0.28],
		[587.33, 523.25, 0.3, "sine", 0.26],
		[523.25, 392.0, 0.5, "sine", 0.24],
	])

static func play_bass_rumble() -> void:
	# Low sustained rumble (Spider-Man "Prowler"-style), not a quick thump -
	# an "impending doom" telegraph, e.g. a boss about to appear.
	_play("bass_rumble", [
		[70.0, 55.0, 0.4, "square", 0.5],
		[55.0, 40.0, 0.4, "noise", 0.35],
		[45.0, 30.0, 0.5, "square", 0.55],
	])

static func play_anime_wow() -> void:
	# Ascending pitch-warble exaggerated-surprise sting for a big positive
	# moment on top of whatever else is already playing there.
	_play("anime_wow", [
		[300.0, 900.0, 0.12, "sine", 0.35],
		[850.0, 1400.0, 0.1, "sine", 0.4],
		[1300.0, 1800.0, 0.14, "sine", 0.42],
	])

static func play_defeat_stab() -> void:
	# Short dramatic descending synth/brass stab (Fortnite-style) for the
	# common "you lost the level" case - play_coffin_dance() below is the
	# rarer, bigger version of this same beat.
	_play("defeat_stab", [
		[440.0, 440.0, 0.05, "saw", 0.5],
		[349.23, 349.23, 0.05, "saw", 0.5],
		[293.66, 220.0, 0.3, "saw", 0.55],
	])

static func play_coffin_dance() -> void:
	# A synthesized approximation of "Astronomia"'s driving minor-key
	# riff shape (not the actual melody) - reserved for a level lost with
	# essentially zero progress, not the common per-obstacle fail path, so
	# the joke doesn't wear out.
	_play("coffin_dance", [
		[293.66, 293.66, 0.12, "square", 0.4], [349.23, 349.23, 0.12, "square", 0.4],
		[392.0, 392.0, 0.12, "square", 0.42], [349.23, 349.23, 0.12, "square", 0.4],
		[293.66, 293.66, 0.12, "square", 0.4], [349.23, 349.23, 0.12, "square", 0.4],
		[440.0, 440.0, 0.12, "square", 0.44], [392.0, 392.0, 0.18, "square", 0.46],
	])

static func play_projectile_telegraph() -> void:
	# Incoming Projectile telegraph (.todo.md Audio polish round 3) - a
	# short double-blip alarm, distinct from play_intercept()'s resolve
	# sting, played the instant a Missile spawns (its warning-flash phase).
	_play("projectile_telegraph", [
		[500.0, 500.0, 0.06, "square", 0.3],
		[0.0, 0.0, 0.03, "silence", 0.0],
		[500.0, 500.0, 0.06, "square", 0.3],
	])

static func play_drop_good() -> void:
	# Falling Drop good resolve - its own bright chime rather than borrowing
	# play_achievement(), which should stay reserved for real achievements.
	_play("drop_good", [
		[880.0, 880.0, 0.06, "sine", 0.35],
		[1174.66, 1174.66, 0.06, "sine", 0.38],
		[1567.98, 1567.98, 0.12, "sine", 0.42],
	])

## Shop Rework stings (.todo.md) - Defenders/Power-ups feedback.

static func play_goy_pew() -> void:
	# NPC Goy auto-intercept: quick rising-then-falling laser blip, distinct
	# from play_intercept()'s manual-tap sting so auto vs manual reads apart.
	_play("goy_pew", [
		[1400.0, 2200.0, 0.04, "square", 0.35],
		[2200.0, 900.0, 0.06, "sine", 0.4],
	])

## Stinky Mode (.todo.md) - whole-mode entry/exit stings, distinct from the
## existing one-off play_stinky() honk (still used per-hit by
## fail_feedback.gd) so a full three-hit streak reads as "a mode changed,"
## not just another buzzer. Entry descends (bad), exit ascends (relief) -
## same mirrored shape as play_alpha_activate()'s rising stack, just the
## noise/square "fart" family instead of clean tones.
static func play_stinky_enter() -> void:
	_play("stinky_enter", [
		[320.0, 160.0, 0.1, "noise", 0.4],
		[260.0, 110.0, 0.12, "square", 0.42],
		[180.0, 70.0, 0.14, "noise", 0.4],
		[130.0, 45.0, 0.2, "square", 0.44],
	])

static func play_stinky_exit() -> void:
	_play("stinky_exit", [
		[70.0, 130.0, 0.08, "square", 0.35],
		[110.0, 200.0, 0.08, "noise", 0.3],
		[180.0, 320.0, 0.12, "sine", 0.4],
	])

static var _stinky_player: AudioStreamPlayer = null

# Dedicated (non-pooled) player, same reasoning as play_alpha_loop()/
# play_overclock_loop() - a held multi-second drone can't survive the shared
# round-robin pool.
static func play_stinky_loop() -> void:
	Settings.ensure_buses()
	if _stinky_player == null:
		_stinky_player = AudioStreamPlayer.new()
		_stinky_player.bus = "SFX"
		_root().add_child(_stinky_player)
	_stinky_player.stream = _build_stinky_loop()
	_stinky_player.volume_db = -12.0
	_stinky_player.play()

static func stop_stinky_loop() -> void:
	if _stinky_player != null:
		_stinky_player.stop()

static func _build_stinky_loop() -> AudioStreamWAV:
	var key := "stinky_loop"
	if _cache.has(key):
		return _cache[key]

	# Low wobbling buzz + a thin noise layer for a "wet fart drone" texture,
	# integer cycle counts across `duration` so the loop point never clicks.
	var duration := 0.6
	var sample_count: int = int(duration * MIX_RATE)
	var bytes := PackedByteArray()
	bytes.resize(sample_count * 2)
	for i in range(sample_count):
		var t: float = float(i) / float(MIX_RATE)
		var tone: float = sin(t * TAU * 70.0) * 0.5 + sin(t * TAU * 95.3) * 0.3
		var wobble: float = 0.6 + 0.4 * sin(t * TAU * 5.0)
		var noise: float = randf_range(-1.0, 1.0) * 0.08
		var sample: float = clampf((tone * wobble + noise) * 0.22, -1.0, 1.0)
		bytes.encode_s16(i * 2, int(sample * 32767.0))

	var wav := AudioStreamWAV.new()
	wav.data = bytes
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = sample_count
	_cache[key] = wav
	return wav

static func play_shield_pop() -> void:
	# Shared "a hit was absorbed" sting for NPC Bodyguard and Combo Shield -
	# a bright rising ping that pops down into a short thud.
	_play("shield_pop", [
		[500.0, 900.0, 0.05, "sine", 0.4],
		[900.0, 500.0, 0.1, "square", 0.35],
	])

## Hyperfocus (.todo.md Mode Stacking) - fires alongside play_shield_pop()
## when a Combo Shield block lands during an already-high combo. A sharp
## downward sweep settling into a low sustained tone, selling "focus
## snapping in" rather than a reward chime.
static func play_hyperfocus_enter() -> void:
	_play("hyperfocus_enter", [
		[1200.0, 300.0, 0.18, "sine", 0.4],
		[220.0, 180.0, 0.22, "square", 0.3],
	])

## Title screen tappable floaters (.todo.md Title Screen Overhaul) - a short
## bright blip whose pitch climbs with `tier` (the floater's own tap count),
## so mashing the same one repeatedly feels like it's "charging up" toward
## its pop. tier is clamped so it never gets silly-high pitched.
static func play_menu_boop(tier: int = 1) -> void:
	var t: int = clampi(tier, 1, 8)
	var base: float = 480.0 + float(t) * 90.0
	_play("menu_boop_%d" % t, [[base, base * 1.6, 0.07, "sine", 0.4]])

static var _overclock_player: AudioStreamPlayer = null

# Dedicated (non-pooled) player, same reasoning as play_alpha_loop() - an
# ~8s+ hold can't survive the shared round-robin pool.
static func play_overclock_loop() -> void:
	Settings.ensure_buses()
	if _overclock_player == null:
		_overclock_player = AudioStreamPlayer.new()
		_overclock_player.bus = "SFX"
		_root().add_child(_overclock_player)
	_overclock_player.stream = _build_overclock_loop()
	_overclock_player.volume_db = -10.0
	_overclock_player.play()

static func stop_overclock_loop() -> void:
	if _overclock_player != null:
		_overclock_player.stop()

static func _build_overclock_loop() -> AudioStreamWAV:
	var key := "overclock_loop"
	if _cache.has(key):
		return _cache[key]

	var duration := 0.4
	var sample_count: int = int(duration * MIX_RATE)
	var bytes := PackedByteArray()
	bytes.resize(sample_count * 2)
	for i in range(sample_count):
		var t: float = float(i) / float(MIX_RATE)
		var tone: float = sin(t * TAU * 220.0) * 0.4 + sin(t * TAU * 440.3) * 0.3
		var buzz: float = 0.6 + 0.4 * sin(t * TAU * 8.0)
		var sample: float = clampf(tone * buzz * 0.22, -1.0, 1.0)
		bytes.encode_s16(i * 2, int(sample * 32767.0))

	var wav := AudioStreamWAV.new()
	wav.data = bytes
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = sample_count
	_cache[key] = wav
	return wav

# Dedicated (non-pooled) player so an ~8s hum can't get stolen mid-play by
# the shared round-robin pool the way a one-shot _play() call would.
static func play_alpha_loop() -> void:
	Settings.ensure_buses()
	if _alpha_player == null:
		_alpha_player = AudioStreamPlayer.new()
		_alpha_player.bus = "SFX"
		_root().add_child(_alpha_player)
	_alpha_player.stream = _build_alpha_loop()
	_alpha_player.volume_db = -8.0
	_alpha_player.play()

static func stop_alpha_loop() -> void:
	if _alpha_player != null:
		_alpha_player.stop()

static func _build_alpha_loop() -> AudioStreamWAV:
	var key := "alpha_loop"
	if _cache.has(key):
		return _cache[key]

	# Two constant tones + a tremolo, all with an integer number of cycles
	# across `duration` so the buffer loops with no phase-discontinuity click.
	var duration := 0.5
	var sample_count: int = int(duration * MIX_RATE)
	var bytes := PackedByteArray()
	bytes.resize(sample_count * 2)
	for i in range(sample_count):
		var t: float = float(i) / float(MIX_RATE)
		var tone: float = sin(t * TAU * 880.0) * 0.5 + sin(t * TAU * 1320.0) * 0.25
		var trem: float = 0.7 + 0.3 * sin(t * TAU * 2.0)
		var sample: float = clampf(tone * trem * 0.18, -1.0, 1.0)
		bytes.encode_s16(i * 2, int(sample * 32767.0))

	var wav := AudioStreamWAV.new()
	wav.data = bytes
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = sample_count
	_cache[key] = wav
	return wav

## Overclocked Rizz (.todo.md Mode Stacking & Secret Synergies) - a mode
## nested inside Alpha Life, so its activation sting sits an octave-plus
## above play_alpha_activate() and its loop layers a brighter, faster-
## tremolo tone on top of play_alpha_loop() rather than replacing it.

static func play_overclocked_rizz_activate() -> void:
	_play("overclocked_rizz_activate", [
		[660.0, 660.0, 0.05, "square", 0.35],
		[990.0, 990.0, 0.05, "square", 0.38],
		[1320.0, 1320.0, 0.05, "square", 0.4],
		[1980.0, 1980.0, 0.14, "sine", 0.5],
	])

static var _overclocked_rizz_player: AudioStreamPlayer = null

# Dedicated (non-pooled) player, same reasoning as play_alpha_loop() - layers
# alongside it rather than replacing it, so both need to survive independently.
static func play_overclocked_rizz_loop() -> void:
	Settings.ensure_buses()
	if _overclocked_rizz_player == null:
		_overclocked_rizz_player = AudioStreamPlayer.new()
		_overclocked_rizz_player.bus = "SFX"
		_root().add_child(_overclocked_rizz_player)
	_overclocked_rizz_player.stream = _build_overclocked_rizz_loop()
	_overclocked_rizz_player.volume_db = -11.0
	_overclocked_rizz_player.play()

static func stop_overclocked_rizz_loop() -> void:
	if _overclocked_rizz_player != null:
		_overclocked_rizz_player.stop()

static func _build_overclocked_rizz_loop() -> AudioStreamWAV:
	var key := "overclocked_rizz_loop"
	if _cache.has(key):
		return _cache[key]

	var duration := 0.35
	var sample_count: int = int(duration * MIX_RATE)
	var bytes := PackedByteArray()
	bytes.resize(sample_count * 2)
	for i in range(sample_count):
		var t: float = float(i) / float(MIX_RATE)
		var tone: float = sin(t * TAU * 1320.0) * 0.4 + sin(t * TAU * 1980.3) * 0.25
		var trem: float = 0.6 + 0.4 * sin(t * TAU * 7.0)
		var sample: float = clampf(tone * trem * 0.2, -1.0, 1.0)
		bytes.encode_s16(i * 2, int(sample * 32767.0))

	var wav := AudioStreamWAV.new()
	wav.data = bytes
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = sample_count
	_cache[key] = wav
	return wav

## Synergy sting (.todo.md Mode Stacking) - Aura Magnet pull + Golden Touch
## overlap on a single pickup. Distinct pitch from play_pickup(), layered on
## top of it rather than replacing it, undocumented anywhere in the UI.
static func play_pickup_synergy() -> void:
	_play("pickup_synergy", [
		[1200.0, 1800.0, 0.05, "sine", 0.4],
		[1800.0, 2400.0, 0.08, "sine", 0.35],
	])

## More on-screen interactive chaos (.todo.md) - Mystery Crates, Bonus
## Targets, and near-miss callouts each get their own distinct sting.

static func play_crate_open() -> void:
	_play("crate_open", [
		[500.0, 500.0, 0.05, "square", 0.35],
		[750.0, 750.0, 0.05, "square", 0.38],
		[1000.0, 1500.0, 0.12, "sine", 0.45],
	])

static func play_bonus_target_hit() -> void:
	_play("bonus_target_hit", [
		[900.0, 900.0, 0.05, "sine", 0.4],
		[1300.0, 1300.0, 0.05, "sine", 0.42],
		[1800.0, 1800.0, 0.1, "sine", 0.46],
	])

## A short, sharp whoosh - "that was close," not a real hit or a real reward.
static func play_near_miss() -> void:
	_play("near_miss", [[1400.0, 700.0, 0.06, "square", 0.3]])
