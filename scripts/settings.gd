class_name Settings

## Dedicated small save file (.todo.md Core UX: Options screen), deliberately
## separate from SaveSystem.gd's user://save.json - "No persistent game
## state except cleared levels" wipes gameplay progress every relaunch, but
## audio/vibration prefs must survive that wipe untouched.

const SETTINGS_PATH := "user://settings.json"

static var sfx_volume: float = 1.0 # 0..1, drives the "SFX" audio bus
static var music_volume: float = 1.0 # 0..1, drives the "Music" audio bus
static var vibration_enabled: bool = true

static var _loaded: bool = false
static var _buses_ready: bool = false

static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if not f:
		return
	var text := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	sfx_volume = clampf(parsed.get("sfx_volume", 1.0), 0.0, 1.0)
	music_volume = clampf(parsed.get("music_volume", 1.0), 0.0, 1.0)
	vibration_enabled = parsed.get("vibration", true)

## Lazily creates the "SFX"/"Music" audio buses the first time any sound
## plays (sfx.gd/music.gd both call this before touching their players) -
## the bus approach the .todo.md item called "less invasive" than a stored
## multiplier applied at every playback call site.
static func ensure_buses() -> void:
	if _buses_ready:
		return
	_buses_ready = true
	ensure_loaded()
	if AudioServer.get_bus_index("SFX") == -1:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, "SFX")
	if AudioServer.get_bus_index("Music") == -1:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, "Music")
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), db_for_linear(sfx_volume))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), db_for_linear(music_volume))

static func db_for_linear(v: float) -> float:
	return -80.0 if v <= 0.0 else linear_to_db(v)

static func set_sfx_volume(v: float) -> void:
	sfx_volume = clampf(v, 0.0, 1.0)
	var idx := AudioServer.get_bus_index("SFX")
	if idx != -1:
		AudioServer.set_bus_volume_db(idx, db_for_linear(sfx_volume))
	_save()

static func set_music_volume(v: float) -> void:
	music_volume = clampf(v, 0.0, 1.0)
	var idx := AudioServer.get_bus_index("Music")
	if idx != -1:
		AudioServer.set_bus_volume_db(idx, db_for_linear(music_volume))
	_save()

static func set_vibration_enabled(v: bool) -> void:
	vibration_enabled = v
	_save()

static func _save() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({
			"sfx_volume": sfx_volume,
			"music_volume": music_volume,
			"vibration": vibration_enabled,
		}))
		f.close()
