class_name Phrases

## Data-driven phrase pools. Extend freely without touching game logic.
const COMBO := ["+RIZZ", "W", "MASSIVE W", "OHIO CERTIFIED", "GYATT", "SIGMA", "NO CAP", "GOATED", "LOCKED IN", "AURA +9000"]
const FAIL := ["RATIO'D", "OHIO'D", "MASSIVE L", "SKILL ISSUE", "NPC BEHAVIOR", "MID", "L + RATIO", "GRIDDY REVOKED", "AURA -9000"]

static func random_combo() -> String:
	return COMBO[randi() % COMBO.size()]

static func random_fail() -> String:
	return FAIL[randi() % FAIL.size()]
