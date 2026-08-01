class_name PowerUps

## Shop Rework - Aura Power-ups (see .todo.md). Three shapes of purchase:
## "tiered" ladders up permanently (Aura Magnet), "consumable" is re-buyable
## and refreshes its timer (Overclock Shift, Golden Touch), "unlock" is a
## one-time permanent purchase that then runs its own cooldown (Combo Shield).
const AURA_MAGNET := {
	"id": "aura_magnet", "name": "Aura Magnet", "kind": "tiered",
	"flavor": "pickups curve in from a growing radius instead of sitting still",
	"icon": "res://assets/sprites/pu_aura_magnet.png",
	"tiers": [
		{"cost": 300.0, "radius": 70.0},
		{"cost": 2500.0, "radius": 110.0},
		{"cost": 20000.0, "radius": 150.0},
		{"cost": 150000.0, "radius": 200.0},
		{"cost": 1200000.0, "radius": 260.0},
	],
}
const OVERCLOCK_SHIFT := {
	"id": "overclock_shift", "name": "Overclock Shift", "kind": "consumable",
	"flavor": "doubles idle income for a while - runner + Aura glow orange",
	"icon": "res://assets/sprites/pu_overclock.png",
	"cost": 500.0, "duration": 60.0,
}
const GOLDEN_TOUCH := {
	"id": "golden_touch", "name": "Golden Touch", "kind": "consumable",
	"flavor": "pickups turn gold and pay out 3x while it lasts",
	"icon": "res://assets/sprites/pu_golden_touch.png",
	"cost": 400.0, "duration": 45.0,
}
const COMBO_SHIELD := {
	"id": "combo_shield", "name": "Combo Shield", "kind": "unlock",
	"flavor": "negates your next obstacle hit outright, then recharges",
	"icon": "res://assets/sprites/pu_combo_shield.png",
	"cost": 5000.0, "cooldown": 90.0,
}
# Crazy Power-ups (.todo.md) - two more "consumable" timed Power-ups,
# same re-buyable/refresh-the-timer shape as Overclock Shift/Golden Touch.
const FIVE_LANE_EXPANSION := {
	"id": "five_lane_expansion", "name": "5-Lane Expansion", "kind": "consumable",
	"flavor": "splits the track into 5 lanes for a while - more paths, more pickups",
	"icon": "res://assets/sprites/pu_five_lane.png",
	"cost": 3500.0, "duration": 30.0,
}
const RUNNER_CLONES := {
	"id": "runner_clones", "name": "Runner Clones", "kind": "consumable",
	"flavor": "ghost clones auto-collect pickups in every other lane",
	"icon": "res://assets/sprites/pu_runner_clones.png",
	"cost": 4000.0, "duration": 30.0,
}
# Mode Stacking & Secret Synergies (.todo.md "More modes to build toward") -
# opt-in double-edged-sword: massively boosts Aura gain AND hazard density/
# spawn rate for its (short, on purpose) duration. Locked behind triggering
# Overclocked Rizz a few times first (main.gd.is_consumable_unlocked()) so
# it reads as a discovered milestone, not just another flat shop purchase.
const FERAL_MODE := {
	"id": "feral_mode", "name": "Feral Mode", "kind": "consumable",
	"flavor": "massive Aura gain, massively denser hazards - lean into the chaos",
	"icon": "res://assets/sprites/pu_feral_mode.png",
	"cost": 6000.0, "duration": 20.0,
}

const LIST := [AURA_MAGNET, OVERCLOCK_SHIFT, GOLDEN_TOUCH, COMBO_SHIELD, FIVE_LANE_EXPANSION, RUNNER_CLONES, FERAL_MODE]
