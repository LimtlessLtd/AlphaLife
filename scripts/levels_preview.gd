class_name LevelsPreview

## Data for the title screen's scrolling ticker advertising the 12-level
## Level Mode (see .todo.md "Level Mode"). This is just the marquee text,
## kept in sync by hand since it's cosmetic only (no gameplay reads this) -
## the actual level list lives in level_defs.gd.
const NEXT_LEVELS := [
	"1. SKIBIDI SEWER SPRINT",
	"2. OHIO GAUNTLET",
	"3. RIZZ OR GET RATIO'D",
	"4. GYAT GOLEM BOSS RUSH",
	"5. SIGMA GRINDSET GAUNTLET",
	"6. FANUM TAX HEIST",
	"7. MEWING MARATHON",
	"8. NPC FARM DECOY RUN",
	"9. GRIDDY PATTERN GAUNTLET",
	"10. GLITCH NPC OVERRIDE",
	"11. AURA +9000 OVERDRIVE",
	"12. BOSS: THE ALGORITHM",
]

static func marquee_text() -> String:
	return "LEVEL MODE UNLOCKED — 12 LEVELS:   " + "   •   ".join(NEXT_LEVELS) + "   •   "
