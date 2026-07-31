class_name Generators

## Idle-income generators, ordered cheapest to most unhinged.
## cost = base_cost * growth ^ owned_count (standard idle-game curve).
const LIST := [
	{"id": "npc_farmer", "name": "NPC Farmer", "flavor": "no thoughts, only farm", "base_cost": 15.0, "growth": 1.14, "rate": 0.5, "icon": "res://assets/sprites/gen_npc_farmer.svg"},
	{"id": "gyat_golem", "name": "Gyat Golem", "flavor": "made entirely of aura and bad decisions", "base_cost": 100.0, "growth": 1.15, "rate": 3.0, "icon": "res://assets/sprites/gen_gyat_golem.svg"},
	{"id": "sigma_goblin", "name": "Sigma Goblin", "flavor": "grindset-pilled, never blinks", "base_cost": 1100.0, "growth": 1.16, "rate": 20.0, "icon": "res://assets/sprites/gen_sigma_goblin.svg"},
	{"id": "ohio_rizzler", "name": "Ohio Rizzler", "flavor": "so back it looped around to front", "base_cost": 12000.0, "growth": 1.17, "rate": 120.0, "icon": "res://assets/sprites/gen_ohio_rizzler.svg"},
	{"id": "skibidi_uncle", "name": "Skibidi Uncle", "flavor": "unemployed, undefeated, unbothered", "base_cost": 130000.0, "growth": 1.18, "rate": 800.0, "icon": "res://assets/sprites/gen_skibidi_uncle.svg"},
	{"id": "fanum_tax_collector", "name": "Fanum Tax Collector", "flavor": "takes 30% of everything, including your Aura", "base_cost": 1400000.0, "growth": 1.19, "rate": 5000.0, "icon": "res://assets/sprites/gen_fanum_tax.svg"},
	{"id": "mewing_monk", "name": "Mewing Monk", "flavor": "achieved enlightenment via jawline alone", "base_cost": 20000000.0, "growth": 1.2, "rate": 30000.0, "icon": "res://assets/sprites/gen_mewing_monk.svg"},
]

static func cost_for(index: int, owned_count: int) -> float:
	var def: Dictionary = LIST[index]
	return def.base_cost * pow(def.growth, owned_count)
