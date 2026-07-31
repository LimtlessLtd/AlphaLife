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

static func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root

static func _get_player() -> AudioStreamPlayer:
	if _pool.size() < POOL_SIZE:
		var p := AudioStreamPlayer.new()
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

	var total_samples: int = 0
	for n in notes:
		total_samples += int(n[2] * MIX_RATE)

	var bytes := PackedByteArray()
	bytes.resize(total_samples * 2)

	var offset: int = 0
	for n in notes:
		var freq_start: float = n[0]
		var freq_end: float = n[1]
		var duration: float = n[2]
		var wave: String = n[3]
		var volume: float = n[4]
		var sample_count: int = int(duration * MIX_RATE)
		var phase: float = 0.0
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
				_:
					raw = sin(phase * TAU)
			# quick in/out fade so segments never click at their edges
			var fade: float = clampf(minf(t, 1.0 - t) * 12.0, 0.0, 1.0)
			var sample: float = clampf(raw * volume * fade, -1.0, 1.0)
			bytes.encode_s16(offset, int(sample * 32767.0))
			offset += 2

	var wav := AudioStreamWAV.new()
	wav.data = bytes
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	_cache[key] = wav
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
