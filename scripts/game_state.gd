class_name GameState

## Tiny cross-scene transient channel - not persisted (see save_system.gd for
## that). LevelSelect sets pending_level_id right before changing to
## Main.tscn; main.gd reads and clears it in _ready(). Empty string means
## "endless mode" everywhere this is read.
static var pending_level_id: String = ""

## Campaign-session carryover (currency + upgrades) - in-memory only, never
## touches disk. main.gd snapshots its full run-state in here right before
## handing off to LevelSelect.tscn after finishing a level
## (_on_result_continue()), so picking the next level (or endless, via
## LevelSelect's own button) keeps everything earned so far. The one
## deliberate wipe boundary is reaching TitleScreen.tscn - whether from app
## start, the MENU button, or LevelSelect's own "< TITLE" button - which
## always clears this (title_screen.gd._ready()). Individual level/endless
## transitions in between never wipe it themselves.
static var session_snapshot: Dictionary = {}

static func has_session() -> bool:
	return not session_snapshot.is_empty()

static func save_session(data: Dictionary) -> void:
	session_snapshot = data

static func clear_session() -> void:
	session_snapshot = {}

## Ghost replay (.todo.md Fresh Ideas) - endless-mode-only, session-scoped
## like everything else that isn't cleared_levels/grindset_tokens. Separate
## static vars rather than folded into session_snapshot since they're not
## part of main.gd's own save/restore shape - a translucent ghost runner.png
## replaying whichever endless run holds the current best combo, so the
## next endless run has something to race against. ghost_recording is an
## Array[int] of lane indices sampled at a fixed interval (main.gd's
## GHOST_SAMPLE_INTERVAL) - simple enough to not need timestamps as long as
## playback samples at that exact same interval.
static var ghost_recording: Array = []
static var ghost_best_combo: int = 0

static func clear_ghost() -> void:
	ghost_recording = []
	ghost_best_combo = 0

static func is_unlocked(id: String, cleared: Dictionary) -> bool:
	var def: Dictionary = LevelDefs.get_def(id)
	if def.is_empty():
		return false
	if def.get("secret", false):
		# Secret Level 13 (.todo.md) - unlocked once every non-secret level
		# is cleared, not a single unlock_requires prerequisite. General
		# enough that a second/third secret level could reuse this exact
		# gate later (.todo.md "Room to grow into a second act").
		for other in LevelDefs.LIST:
			if not other.get("secret", false) and not cleared.get(other.id, false):
				return false
		return true
	var req: String = def.get("unlock_requires", "")
	if req == "":
		return true
	return cleared.get(req, false)
