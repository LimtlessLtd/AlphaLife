class_name Phrases

## Data-driven phrase pools. Extend freely without touching game logic.
const COMBO := ["+RIZZ", "W", "MASSIVE W", "OHIO CERTIFIED", "GYATT", "SIGMA", "NO CAP", "GOATED", "LOCKED IN", "AURA +9000", "COOKING", "SHEESH", "BUSSIN", "SKRRT", "67!!"]
const FAIL := ["RATIO'D", "OHIO'D", "MASSIVE L", "SKILL ISSUE", "NPC BEHAVIOR", "MID", "L + RATIO", "GRIDDY REVOKED", "AURA -9000", "SYBAU", "CHEUGY", "DELULU"]
## Level 12's finale-only victory pool - louder/more final than the
## per-pickup COMBO phrases, reserved for beating The Algorithm.
const VICTORY := ["THE ALGORITHM IS DEAD", "YOU BEAT THE SYSTEM", "TOUCH GRASS, CHAMPION", "CERTIFIED GOAT", "GG NO RE", "MAIN CHARACTER ENERGY"]
## Stinky Mode's entry slam (.todo.md) - the punishment-side counterpart to
## ALPHA LIFE's spawn_slam(), fired once when three hits in a row lands.
const STINKY := ["STINKY MODE", "YOU SMELL THAT?", "CODE BROWN", "AURA CONTAMINATED", "RATIO STENCH"]

static func random_combo() -> String:
	return COMBO[randi() % COMBO.size()]

static func random_fail() -> String:
	return FAIL[randi() % FAIL.size()]

static func random_victory() -> String:
	return VICTORY[randi() % VICTORY.size()]

static func random_stinky() -> String:
	return STINKY[randi() % STINKY.size()]
