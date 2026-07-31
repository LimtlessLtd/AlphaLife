class_name LevelsPreview

## Teaser data for the title screen's scrolling "COMING SOON" ticker. Full
## level design docs live in .todo.md under "NEXT PROJECT: Level Mode" -
## this is just the marquee text, kept in sync by hand since it's cosmetic
## only (no gameplay reads this).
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
	return "COMING SOON — 12 LEVELS:   " + "   •   ".join(NEXT_LEVELS) + "   •   "
