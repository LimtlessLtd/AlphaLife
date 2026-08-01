class_name Generators

## Idle-income generators, ordered cheapest to most unhinged.
## cost = base_cost * growth ^ owned_count (standard idle-game curve).
const LIST := [
	{"id": "npc_farmer", "name": "NPC Farmer", "flavor": "no thoughts, only farm", "base_cost": 15.0, "growth": 1.14, "rate": 0.5, "icon": "res://assets/sprites/gen_npc_farmer.png"},
	{"id": "gyat_golem", "name": "Gyat Golem", "flavor": "made entirely of aura and bad decisions", "base_cost": 100.0, "growth": 1.15, "rate": 3.0, "icon": "res://assets/sprites/gen_gyat_golem.png"},
	{"id": "sigma_goblin", "name": "Sigma Goblin", "flavor": "grindset-pilled, never blinks", "base_cost": 1100.0, "growth": 1.16, "rate": 20.0, "icon": "res://assets/sprites/gen_sigma_goblin.png"},
	{"id": "ohio_rizzler", "name": "Ohio Rizzler", "flavor": "so back it looped around to front", "base_cost": 12000.0, "growth": 1.17, "rate": 120.0, "icon": "res://assets/sprites/gen_ohio_rizzler.png"},
	{"id": "skibidi_uncle", "name": "Skibidi Uncle", "flavor": "unemployed, undefeated, unbothered", "base_cost": 130000.0, "growth": 1.18, "rate": 800.0, "icon": "res://assets/sprites/gen_skibidi_uncle.png"},
	{"id": "fanum_tax_collector", "name": "Fanum Tax Collector", "flavor": "takes 30% of everything, including your Aura", "base_cost": 1400000.0, "growth": 1.19, "rate": 5000.0, "icon": "res://assets/sprites/gen_fanum_tax.png"},
	{"id": "mewing_monk", "name": "Mewing Monk", "flavor": "achieved enlightenment via jawline alone", "base_cost": 20000000.0, "growth": 1.2, "rate": 30000.0, "icon": "res://assets/sprites/gen_mewing_monk.png"},
	# Meme Content Refresh (.todo.md) - Italian Brainrot cast, the two new
	# top-tier entries the economy has room for above Mewing Monk.
	# prestige_requires (.todo.md Fresh Ideas Prestige/Rebirth - "unlocking
	# shop tiers past Mewing Monk's cost") gates them behind Grindset Tokens
	# on top of Aura - main.gd.is_generator_unlocked() reads it, 0/absent
	# everywhere else in this list means no gate.
	{"id": "tralalero_tralala", "name": "Tralalero Tralala", "flavor": "three-legged shark, never taking off the sneakers", "base_cost": 220000000.0, "growth": 1.21, "rate": 180000.0, "icon": "res://assets/sprites/gen_tralalero_tralala.png", "prestige_requires": 1},
	{"id": "bombardiro_crocodilo", "name": "Bombardiro Crocodilo", "flavor": "crocodile fused with a bomber plane, deeply unwell", "base_cost": 2400000000.0, "growth": 1.22, "rate": 1080000.0, "icon": "res://assets/sprites/gen_bombardiro_crocodilo.png", "prestige_requires": 2},
]

static func cost_for(index: int, owned_count: int) -> float:
	var def: Dictionary = LIST[index]
	return def.base_cost * pow(def.growth, owned_count)
