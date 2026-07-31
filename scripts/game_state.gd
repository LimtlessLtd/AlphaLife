class_name GameState

## Tiny cross-scene transient channel - not persisted (see save_system.gd for
## that). LevelSelect sets pending_level_id right before changing to
## Main.tscn; main.gd reads and clears it in _ready(). Empty string means
## "endless mode" everywhere this is read.
static var pending_level_id: String = ""

static func is_unlocked(id: String, cleared: Dictionary) -> bool:
	var def: Dictionary = LevelDefs.get_def(id)
	if def.is_empty():
		return false
	var req: String = def.get("unlock_requires", "")
	if req == "":
		return true
	return cleared.get(req, false)
