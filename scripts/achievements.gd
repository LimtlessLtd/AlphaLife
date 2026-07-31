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
]
