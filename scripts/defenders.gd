class_name Defenders

## Shop Rework - Defenders (see .todo.md). Each entry gets its own persistent
## companion sprite per owned copy (main.gd/defender_companion.gd), with two
## independent upgrade axes: Count (stackable, cost curve like
## Generators.cost_for) and Tier (upgrade table below, applies to every
## owned copy at once). `trigger` says what kind of hit each companion
## auto-defends against - "projectile" actively hunts Incoming Projectiles
## every frame (main.gd._update_defenders), "obstacle" is consumed
## reactively from main.gd._on_obstacle_hit().
const LIST := [
	{
		"id": "npc_goy", "name": "NPC Goy",
		"flavor": "auto-intercepts one Incoming Projectile per cooldown",
		"icon": "res://assets/sprites/def_npc_goy.png",
		"trigger": "projectile",
		"count_growth": 1.35,
		"tiers": [
			{"cost": 250.0, "cooldown": 60.0},
			{"cost": 2000.0, "cooldown": 45.0},
			{"cost": 15000.0, "cooldown": 20.0},
			{"cost": 120000.0, "cooldown": 5.0},
			{"cost": 1000000.0, "cooldown": 1.0},
		],
	},
	{
		"id": "npc_bodyguard", "name": "NPC Bodyguard",
		"flavor": "absorbs one lane obstacle hit per cooldown, no combo lost",
		"icon": "res://assets/sprites/def_npc_bodyguard.png",
		"trigger": "obstacle",
		"count_growth": 1.35,
		"tiers": [
			{"cost": 400.0, "cooldown": 90.0},
			{"cost": 3200.0, "cooldown": 65.0},
			{"cost": 24000.0, "cooldown": 35.0},
			{"cost": 190000.0, "cooldown": 12.0},
			{"cost": 1500000.0, "cooldown": 3.0},
		],
	},
]

## Cost of the next owned copy - tier-0 cost equals the "(buy)" first-tier
## cost, so buying the very first copy of a Defender both deploys it and
## grants Tier 1 in one purchase (see main.gd.buy_defender()).
static func count_cost_for(index: int, owned_count: int) -> float:
	var def: Dictionary = LIST[index]
	var base_cost: float = def.tiers[0].cost
	return base_cost * pow(def.count_growth, owned_count)

## current_tier is 0 (not yet owned) or 1..tiers.size(). Returns -1 once maxed.
static func tier_cost_for(index: int, current_tier: int) -> float:
	var def: Dictionary = LIST[index]
	if current_tier <= 0 or current_tier >= def.tiers.size():
		return -1.0
	return def.tiers[current_tier].cost

static func cooldown_for(index: int, tier: int) -> float:
	if tier <= 0:
		return -1.0
	var def: Dictionary = LIST[index]
	return def.tiers[tier - 1].cooldown
