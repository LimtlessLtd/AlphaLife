class_name Achievements

## Each entry fires once, the first time `check` stat reaches `value`.
const LIST := [
	{"id": "first_aura", "desc": "Collect your first Aura", "check": "total_collected", "value": 1.0},
	{"id": "hundred_aura", "desc": "Collect 100 Aura", "check": "total_collected", "value": 100.0},
	{"id": "thousand_aura", "desc": "Collect 1,000 Aura", "check": "total_collected", "value": 1000.0},
	{"id": "ten_k_aura", "desc": "Collect 10,000 Aura", "check": "total_collected", "value": 10000.0},
	{"id": "first_fail", "desc": "Fail for the first time", "check": "total_fails", "value": 1.0},
	{"id": "ten_fails", "desc": "Fail 10 times (skill issue)", "check": "total_fails", "value": 10.0},
	{"id": "fifty_fails", "desc": "Fail 50 times (certified NPC)", "check": "total_fails", "value": 50.0},
	{"id": "first_buy", "desc": "Hire your first generator", "check": "generators_owned", "value": 1.0},
	{"id": "ten_generators", "desc": "Own 10 generators total", "check": "generators_owned", "value": 10.0},
	{"id": "combo_10", "desc": "Reach a 10x combo", "check": "best_combo", "value": 10.0},
	{"id": "combo_25", "desc": "Reach a 25x combo", "check": "best_combo", "value": 25.0},
	{"id": "combo_50", "desc": "Reach a 50x combo", "check": "best_combo", "value": 50.0},
	# Meme Content Refresh (.todo.md) - "67" easter egg. Undocumented like the
	# Mode Stacking synergy achievements below; nothing in the UI hints a
	# specific combo number matters.
	{"id": "combo_67", "desc": "Reach a 67x combo (six seven)", "check": "best_combo", "value": 67.0},
	# Mode Stacking & Secret Synergies (.todo.md) - undocumented on purpose,
	# no hint anywhere it exists until it fires. "check" is fed by
	# main.gd._active_chaos_system_count() every _check_achievements() call.
	{"id": "chaos_overload", "desc": "Have 5+ chaos systems active at once", "check": "active_chaos_systems", "value": 5.0},
]

## Level Mode clear achievements - unlocked directly by main.gd._end_level()
## on a win, not through the generic stats-threshold loop above (a level
## clear is a one-shot event, not a running stat), so these live in a
## separate list purely for their description text/badge label.
const LEVEL_LIST := [
	{"id": "level1_clear", "desc": "Clear Skibidi Sewer Sprint"},
	{"id": "level2_clear", "desc": "Clear Ohio Gauntlet"},
	{"id": "level3_clear", "desc": "Clear Rizz or Get Ratio'd"},
	{"id": "level4_clear", "desc": "Clear Gyat Golem Boss Rush"},
	{"id": "level5_clear", "desc": "Clear Sigma Grindset Gauntlet"},
	{"id": "level6_clear", "desc": "Clear Fanum Tax Heist"},
	{"id": "level7_clear", "desc": "Clear Mewing Marathon"},
	{"id": "level8_clear", "desc": "Clear NPC Farm Decoy Run"},
	{"id": "level9_clear", "desc": "Clear Griddy Pattern Gauntlet"},
	{"id": "level10_clear", "desc": "Clear Glitch NPC Override"},
	{"id": "level11_clear", "desc": "Clear Aura +9000 Overdrive"},
	{"id": "level12_clear", "desc": "Defeat The Algorithm"},
	# Endgame chaos ceiling (.todo.md) stretch achievement - unlocked directly
	# by main.gd._end_level() alongside level12_clear, not through the
	# generic stats-threshold loop (this one needs a "<=" check against a
	# per-run counter, which that loop doesn't support). Explicitly rewards
	# the automation-investment playstyle (maxed Defenders/Alpha kit doing
	# the work) over manual reflexes.
	{"id": "level12_afk_clear", "desc": "Defeat The Algorithm with 5 or fewer manual taps"},
	# Secret Level 13 (.todo.md) - unlocked directly by space_world.gd's own
	# _end_level(), same one-shot-event shape as every other level_clear
	# entry above (not through main.gd at all - this level never runs there).
	{"id": "level13_clear", "desc": "Clear the secret Space World level"},
]

static func get_level_desc(id: String) -> String:
	for a in LEVEL_LIST:
		if a.id == id:
			return a.desc
	return "Level Cleared"
