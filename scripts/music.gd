class_name Music

## Procedural background music, same philosophy as sfx.gd: everything is
## synthesized PCM via SFX.synthesize() at runtime, so there's no bundled
## audio file and zero risk of a copyrighted clip ending up in this repo.
##
## Gameplay music is a few short (1.6s) seamlessly-looping stem layers -
## bass, lead, and a brighter "hype" doubling of the lead an octave up -
## all built to the exact same loop length so once started together they
## stay phase-locked forever. set_intensity() just fades the hype layer's
## volume in/out, so the track audibly builds as run_speed/combo climb
## without ever needing to restart or resync anything.
##
## Players are parented to the SceneTree root (like SFX's pool), which
## means they survive scene changes on their own - every scene-change call
## site MUST explicitly stop whichever track it started, or it'll keep
## playing forever underneath the next scene.

static var _title_player: AudioStreamPlayer = null
static var _bass_player: AudioStreamPlayer = null
static var _lead_player: AudioStreamPlayer = null
static var _hype_player: AudioStreamPlayer = null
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
	_bass_player.stream = SFX.synthesize(_BASS_NOTES, true)
	_lead_player.stream = SFX.synthesize(_LEAD_NOTES, true)
	_hype_player.stream = SFX.synthesize(_HYPE_NOTES, true)
	_bass_player.volume_db = -14.0
	_lead_player.volume_db = -16.0
	_hype_player.volume_db = -80.0 # silent until set_intensity() raises it
	# Same-frame play() calls keep all three loops close enough in phase
	# that the shared 1.6s loop length holds them in sync indefinitely.
	_bass_player.play()
	_lead_player.play()
	_hype_player.play()

## t: 0..1 - how "hyped" the gameplay music should read right now (driven
## from main.gd by run_speed/Alpha Life, same signal as the camera shake).
static func set_intensity(t: float) -> void:
	if _hype_player != null:
		_hype_player.volume_db = lerpf(-80.0, -6.0, clampf(t, 0.0, 1.0))

static func stop_gameplay() -> void:
	_gameplay_playing = false
	if _bass_player != null:
		_bass_player.stop()
	if _lead_player != null:
		_lead_player.stop()
	if _hype_player != null:
		_hype_player.stop()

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
const _BASS_NOTES := [
	[130.81, 130.81, 0.4, "square", 0.28], [130.81, 130.81, 0.4, "square", 0.28],
	[98.00, 98.00, 0.4, "square", 0.28], [98.00, 98.00, 0.4, "square", 0.28],
]
const _LEAD_NOTES := [
	[523.25, 523.25, 0.2, "sine", 0.22], [659.25, 659.25, 0.2, "sine", 0.22],
	[783.99, 783.99, 0.2, "sine", 0.22], [1046.50, 1046.50, 0.2, "sine", 0.22],
	[880.00, 880.00, 0.2, "sine", 0.22], [783.99, 783.99, 0.2, "sine", 0.22],
	[659.25, 659.25, 0.2, "sine", 0.22], [587.33, 587.33, 0.2, "sine", 0.22],
]
const _HYPE_NOTES := [
	[1046.50, 1046.50, 0.2, "square", 0.18], [1318.51, 1318.51, 0.2, "square", 0.18],
	[1567.98, 1567.98, 0.2, "square", 0.18], [2093.00, 2093.00, 0.2, "square", 0.18],
	[1760.00, 1760.00, 0.2, "square", 0.18], [1567.98, 1567.98, 0.2, "square", 0.18],
	[1318.51, 1318.51, 0.2, "square", 0.18], [1174.66, 1174.66, 0.2, "square", 0.18],
]
