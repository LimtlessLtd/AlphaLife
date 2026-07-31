class_name Music

## Procedural background music, same philosophy as sfx.gd: everything is
## synthesized PCM via SFX.synthesize() at runtime, so there's no bundled
## audio file and zero risk of a copyrighted clip ending up in this repo.
##
## Gameplay music is a set of short (~1.36s, ~176 BPM-equivalent) seamlessly-
## looping stem layers - bass, lead, a brighter "hype" doubling of the lead
## an octave up, a real kick/hat/snare drum layer (via sfx.gd's "silence"
## wave for rests), and a "drop" layer that only surfaces during Alpha Life -
## all built to the exact same total loop length so once started together
## they stay phase-locked forever. set_intensity() fades the hype layer in/
## out with run_speed/combo; set_drop() swaps the drop layer in/out with
## Alpha Life. Drum/drop layers are bitcrushed (low bit_depth in
## SFX.synthesize()) for a harder, hyperpop-ish character; melodic layers
## stay clean so it doesn't turn to noise.
##
## Players are parented to the SceneTree root (like SFX's pool), which
## means they survive scene changes on their own - every scene-change call
## site MUST explicitly stop whichever track it started, or it'll keep
## playing forever underneath the next scene.

static var _title_player: AudioStreamPlayer = null
static var _bass_player: AudioStreamPlayer = null
static var _lead_player: AudioStreamPlayer = null
static var _hype_player: AudioStreamPlayer = null
static var _drum_player: AudioStreamPlayer = null
static var _drop_player: AudioStreamPlayer = null
static var _title_playing: bool = false
static var _gameplay_playing: bool = false

static func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root

static func _ensure_player(existing: AudioStreamPlayer) -> AudioStreamPlayer:
	if existing != null:
		return existing
	var p := AudioStreamPlayer.new()
	_root().add_child(p)
	return p

static func play_title() -> void:
	if _title_playing:
		return
	_title_playing = true
	_title_player = _ensure_player(_title_player)
	_title_player.stream = SFX.synthesize(_TITLE_NOTES, true)
	_title_player.volume_db = -10.0
	_title_player.play()

static func stop_title() -> void:
	_title_playing = false
	if _title_player != null:
		_title_player.stop()

static func play_gameplay() -> void:
	if _gameplay_playing:
		return
	_gameplay_playing = true
	_bass_player = _ensure_player(_bass_player)
	_lead_player = _ensure_player(_lead_player)
	_hype_player = _ensure_player(_hype_player)
	_drum_player = _ensure_player(_drum_player)
	_drop_player = _ensure_player(_drop_player)
	_bass_player.stream = SFX.synthesize(_BASS_NOTES, true)
	_lead_player.stream = SFX.synthesize(_LEAD_NOTES, true)
	_hype_player.stream = SFX.synthesize(_HYPE_NOTES, true, 6)
	_drum_player.stream = SFX.synthesize(_DRUM_NOTES, true, 5)
	_drop_player.stream = SFX.synthesize(_DROP_NOTES, true, 5)
	_bass_player.volume_db = -14.0
	_lead_player.volume_db = -16.0
	_hype_player.volume_db = -80.0 # silent until set_intensity() raises it
	_drum_player.volume_db = -10.0
	_drop_player.volume_db = -80.0 # silent until set_drop() raises it
	# Same-frame play() calls keep all five loops close enough in phase that
	# the shared ~1.36s loop length holds them in sync indefinitely.
	_bass_player.play()
	_lead_player.play()
	_hype_player.play()
	_drum_player.play()
	_drop_player.play()

## t: 0..1 - how "hyped" the gameplay music should read right now (driven
## from main.gd by run_speed/Alpha Life, same signal as the camera shake).
static func set_intensity(t: float) -> void:
	if _hype_player != null:
		_hype_player.volume_db = lerpf(-80.0, -6.0, clampf(t, 0.0, 1.0))

## active: true while Alpha Life is running - swaps in the busier/louder
## drop layer for the duration, same "ties the power-up to a musical drop"
## idea as set_intensity() but a harder on/off rather than a ramp.
static func set_drop(active: bool) -> void:
	if _drop_player != null:
		_drop_player.volume_db = -4.0 if active else -80.0

static func stop_gameplay() -> void:
	_gameplay_playing = false
	if _bass_player != null:
		_bass_player.stop()
	if _lead_player != null:
		_lead_player.stop()
	if _hype_player != null:
		_hype_player.stop()
	if _drum_player != null:
		_drum_player.stop()
	if _drop_player != null:
		_drop_player.stop()

# All frequencies are C-major-pentatonic (C/D/E/G/A) so any combination of
# these layers stays consonant regardless of how they line up - can't
# audition this by ear during generation, so the scale choice is the safety
# net against anything landing dissonant.
const _TITLE_NOTES := [
	[523.25, 523.25, 0.22, "square", 0.3], [659.25, 659.25, 0.22, "square", 0.3],
	[783.99, 783.99, 0.22, "square", 0.3], [659.25, 659.25, 0.22, "square", 0.3],
	[587.33, 587.33, 0.22, "square", 0.3], [783.99, 783.99, 0.22, "square", 0.3],
	[659.25, 659.25, 0.22, "square", 0.3], [523.25, 523.25, 0.22, "square", 0.3],
]
## Eighth note = 0.17s / quarter = 0.34s -> ~176 BPM (up from ~150 BPM), all
## layers summing to the same 1.36s total loop length so they stay
## phase-locked with the new 16-step (0.085s) drum/drop layers below.
const _BASS_NOTES := [
	[130.81, 130.81, 0.34, "square", 0.28], [130.81, 130.81, 0.34, "square", 0.28],
	[98.00, 98.00, 0.34, "square", 0.28], [98.00, 98.00, 0.34, "square", 0.28],
]
const _LEAD_NOTES := [
	[523.25, 523.25, 0.17, "sine", 0.22], [659.25, 659.25, 0.17, "sine", 0.22],
	[783.99, 783.99, 0.17, "sine", 0.22], [1046.50, 1046.50, 0.17, "sine", 0.22],
	[880.00, 880.00, 0.17, "sine", 0.22], [783.99, 783.99, 0.17, "sine", 0.22],
	[659.25, 659.25, 0.17, "sine", 0.22], [587.33, 587.33, 0.17, "sine", 0.22],
]
const _HYPE_NOTES := [
	[1046.50, 1046.50, 0.17, "square", 0.3], [1318.51, 1318.51, 0.17, "square", 0.3],
	[1567.98, 1567.98, 0.17, "square", 0.3], [2093.00, 2093.00, 0.17, "square", 0.3],
	[1760.00, 1760.00, 0.17, "square", 0.3], [1567.98, 1567.98, 0.17, "square", 0.3],
	[1318.51, 1318.51, 0.17, "square", 0.3], [1174.66, 1174.66, 0.17, "square", 0.3],
]

## Real four-on-the-floor kick/hat/snare, 16 sixteenth-notes at 0.085s each
## (16 * 0.085 = 1.36s, matching the melodic layers' loop length) - kick on
## 1 & 3, snare/clap on 2 & 4, hats on the off-beat "and"s. Kick/snare
## volumes run past 1.0 so synthesize()'s clamp clips them on top of the
## bit_depth=5 quantization passed in play_gameplay() - cheap distortion
## character so the drum layer reads as hard/hyper, not chiptune-clean.
const _DRUM_NOTES := [
	[60.0, 32.0, 0.085, "square", 1.35], [0.0, 0.0, 0.085, "silence", 0.0],
	[4000.0, 3000.0, 0.085, "noise", 0.85], [0.0, 0.0, 0.085, "silence", 0.0],
	[220.0, 170.0, 0.085, "noise", 1.1], [0.0, 0.0, 0.085, "silence", 0.0],
	[4000.0, 3000.0, 0.085, "noise", 0.85], [0.0, 0.0, 0.085, "silence", 0.0],
	[60.0, 32.0, 0.085, "square", 1.35], [0.0, 0.0, 0.085, "silence", 0.0],
	[4000.0, 3000.0, 0.085, "noise", 0.85], [0.0, 0.0, 0.085, "silence", 0.0],
	[220.0, 170.0, 0.085, "noise", 1.1], [0.0, 0.0, 0.085, "silence", 0.0],
	[4000.0, 3000.0, 0.085, "noise", 0.85], [0.0, 0.0, 0.085, "silence", 0.0],
]

## Alpha Life-only "drop" layer (see set_drop()) - a relentless kick/hat 16th
## pulse with no rests, busier and louder than the base drum layer, same
## 1.36s loop length and clip-plus-bitcrush treatment for a harder hit.
const _DROP_NOTES := [
	[65.0, 30.0, 0.085, "square", 1.3], [5200.0, 4200.0, 0.085, "noise", 0.7],
	[65.0, 30.0, 0.085, "square", 1.3], [5200.0, 4200.0, 0.085, "noise", 0.7],
	[65.0, 30.0, 0.085, "square", 1.3], [5200.0, 4200.0, 0.085, "noise", 0.7],
	[65.0, 30.0, 0.085, "square", 1.3], [5200.0, 4200.0, 0.085, "noise", 0.7],
	[65.0, 30.0, 0.085, "square", 1.3], [5200.0, 4200.0, 0.085, "noise", 0.7],
	[65.0, 30.0, 0.085, "square", 1.3], [5200.0, 4200.0, 0.085, "noise", 0.7],
	[65.0, 30.0, 0.085, "square", 1.3], [5200.0, 4200.0, 0.085, "noise", 0.7],
	[65.0, 30.0, 0.085, "square", 1.3], [5200.0, 4200.0, 0.085, "noise", 0.7],
]
