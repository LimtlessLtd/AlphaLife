class_name LevelDefs

## Data for the 12-level Level Mode (see .todo.md "Level Mode").
## One dictionary per level - main.gd/spawner.gd read whichever keys are
## relevant to that level's mechanic via .get(key, default), so each entry
## only needs to carry the fields its own twist actually uses. Order here
## must stay in sync with levels_preview.gd's NEXT_LEVELS array (marquee).
##
## Common fields on every entry: id, index, name, background_theme,
## resource_name, resource_color, goal_type, goal_value, duration,
## fail_limit, unlock_requires, achievement_id, badge_label, enemy_low,
## enemy_high. goal_type is one of: "survive" (goal_value seconds),
## "distance" (goal_value is raw `distance` units - main.gd accrues
## `distance += run_speed * delta`, so at RUN_SPEED_START=520..RUN_SPEED_MAX=
## 1300 px/s this is NOT meters, it's ~50k-85k over a ~80s level - respects
## fail_limit), "count" (goal_value
## level-specific events - see main.gd's level_counter), "retain_ratio"
## (goal_value 0-1), "boss" (goal_value boss kills needed).
const LIST := [
	{
		"id": "sewer_sprint", "index": 1, "name": "Skibidi Sewer Sprint",
		"background_theme": "sewer",
		"resource_name": "Flush Tokens", "resource_color": Color(0.55, 0.9, 0.5),
		"goal_type": "survive", "goal_value": 70.0, "duration": 70.0, "fail_limit": -1,
		"unlock_requires": "", "achievement_id": "level1_clear", "badge_label": "SEWER RAT",
		"enemy_low": "res://assets/sprites/lvl1_toilet.png",
		"enemy_high": "res://assets/sprites/lvl1_pipe_valve.png",
		"beat_interval": 0.8,
	},
	{
		"id": "ohio_gauntlet", "index": 2, "name": "Ohio Gauntlet",
		"background_theme": "ohio",
		"resource_name": "Ohio Shards", "resource_color": Color(0.7, 0.9, 0.3),
		"goal_type": "distance", "goal_value": 60000.0, "duration": 80.0, "fail_limit": 3,
		"unlock_requires": "sewer_sprint", "achievement_id": "level2_clear", "badge_label": "OHIO SURVIVOR",
		"enemy_low": "res://assets/sprites/lvl2_raccoon.png",
		"enemy_high": "res://assets/sprites/lvl2_gnome.png",
		"chaos_calm": 5.0, "chaos_burst": 3.0, "missile_rate": 0.5,
	},
	{
		"id": "rizz_check", "index": 3, "name": "Rizz or Get Ratio'd",
		"background_theme": "rizz_party",
		"resource_name": "Rizz Points", "resource_color": Color(1.0, 0.5, 0.85),
		"goal_type": "count", "goal_value": 6.0, "duration": 90.0, "fail_limit": -1,
		"unlock_requires": "ohio_gauntlet", "achievement_id": "level3_clear", "badge_label": "RIZZ GOD",
		"enemy_low": "res://assets/sprites/lvl3_ratio_bot.png",
		"enemy_high": "res://assets/sprites/lvl3_spam_column.png",
		"rizz_interval_min": 8.0, "rizz_interval_max": 10.0, "rizz_taps": 8, "rizz_window": 2.0,
	},
	{
		"id": "golem_boss", "index": 4, "name": "Gyat Golem Boss Rush",
		"background_theme": "colosseum",
		"resource_name": "Golem Cores", "resource_color": Color(0.85, 0.6, 0.3),
		"goal_type": "boss", "goal_value": 5.0, "duration": 100.0, "fail_limit": -1,
		"unlock_requires": "rizz_check", "achievement_id": "level4_clear", "badge_label": "GOLEM SLAYER",
		"enemy_low": "res://assets/sprites/lvl4_rubble_low.png",
		"enemy_high": "res://assets/sprites/lvl4_rubble_high.png",
		"boss_sprite": "res://assets/sprites/gen_gyat_golem.png",
		"boss_hp": 24.0, "boss_interval": 15.0, "missile_rate": 0.4,
	},
	{
		"id": "sigma_grindset", "index": 5, "name": "Sigma Grindset Gauntlet",
		"background_theme": "grindset_gym",
		"resource_name": "Grind Chips", "resource_color": Color(0.9, 0.75, 0.2),
		"goal_type": "survive", "goal_value": 75.0, "duration": 75.0, "fail_limit": -1,
		"unlock_requires": "golem_boss", "achievement_id": "level5_clear", "badge_label": "SIGMA GRINDSET",
		"enemy_low": "res://assets/sprites/lvl5_drone_low.png",
		"enemy_high": "res://assets/sprites/lvl5_drone_high.png",
		"start_budget": 150.0, "ramp_spike_interval": 12.0,
	},
	{
		"id": "fanum_heist", "index": 6, "name": "Fanum Tax Heist",
		"background_theme": "back_alley_market",
		"resource_name": "Untaxed Aura", "resource_color": Color(0.4, 0.85, 0.5),
		"goal_type": "retain_ratio", "goal_value": 0.7, "duration": 75.0, "fail_limit": -1,
		"unlock_requires": "sigma_grindset", "achievement_id": "level6_clear", "badge_label": "TAX EVADER",
		"enemy_low": "res://assets/sprites/lvl6_thief_low.png",
		"enemy_high": "res://assets/sprites/lvl6_thief_high.png",
		"thief_interval": 6.0,
	},
	{
		"id": "mewing_marathon", "index": 7, "name": "Mewing Marathon",
		"background_theme": "zen_dojo",
		"resource_name": "Zen Droplets", "resource_color": Color(0.6, 0.85, 0.95),
		"goal_type": "survive", "goal_value": 60.0, "duration": 60.0, "fail_limit": -1,
		"unlock_requires": "fanum_heist", "achievement_id": "level7_clear", "badge_label": "MEWING MASTER",
		"enemy_low": "res://assets/sprites/lvl7_monk_low.png",
		"enemy_high": "res://assets/sprites/lvl7_monk_high.png",
		"slow_duration": 45.0, "sprint_duration": 15.0,
	},
	{
		"id": "npc_farm", "index": 8, "name": "NPC Farm Decoy Run",
		"background_theme": "pixel_farm",
		"resource_name": "Farm Tokens", "resource_color": Color(0.95, 0.85, 0.3),
		"goal_type": "count", "goal_value": 20.0, "duration": 80.0, "fail_limit": -1,
		"unlock_requires": "mewing_marathon", "achievement_id": "level8_clear", "badge_label": "FARM HAND",
		"enemy_low": "res://assets/sprites/lvl8_farmer_low.png",
		"enemy_high": "res://assets/sprites/lvl8_farmer_high.png",
		"decoy_chance": 0.35,
	},
	{
		"id": "griddy_pattern", "index": 9, "name": "Griddy Pattern Gauntlet",
		"background_theme": "dance_floor",
		"resource_name": "Griddy Beats", "resource_color": Color(0.95, 0.3, 0.75),
		"goal_type": "count", "goal_value": 8.0, "duration": 85.0, "fail_limit": -1,
		"unlock_requires": "npc_farm", "achievement_id": "level9_clear", "badge_label": "GRIDDY CHAMP",
		"enemy_low": "res://assets/sprites/lvl9_dancer_low.png",
		"enemy_high": "res://assets/sprites/lvl9_dancer_high.png",
		"pattern_len_min": 2, "pattern_len_max": 4,
	},
	{
		"id": "glitch_override", "index": 10, "name": "Glitch NPC Override",
		"background_theme": "corrupted_void",
		"resource_name": "Glitch Bytes", "resource_color": Color(0.3, 1.0, 0.8),
		"goal_type": "survive", "goal_value": 70.0, "duration": 70.0, "fail_limit": -1,
		"unlock_requires": "griddy_pattern", "achievement_id": "level10_clear", "badge_label": "GLITCHED",
		"enemy_low": "res://assets/sprites/lvl10_glitch_low.png",
		"enemy_high": "res://assets/sprites/lvl10_glitch_high.png",
		"glitch_interval": 10.0, "glitch_duration": 4.0,
	},
	{
		"id": "overdrive", "index": 11, "name": "Aura +9000 Overdrive",
		"background_theme": "hyperspeed",
		"resource_name": "Overdrive Cells", "resource_color": Color(1.0, 0.4, 0.2),
		"goal_type": "survive", "goal_value": 60.0, "duration": 60.0, "fail_limit": -1,
		"unlock_requires": "glitch_override", "achievement_id": "level11_clear", "badge_label": "OVERDRIVEN",
		"enemy_low": "res://assets/sprites/lvl11_drone_low.png",
		"enemy_high": "res://assets/sprites/lvl11_drone_high.png",
		"missile_rate": 0.7, "ramp_mult": 5.0, "interval_mult": 0.55,
	},
	{
		"id": "algorithm_boss", "index": 12, "name": "Boss: The Algorithm",
		"background_theme": "glitch_code_void",
		"resource_name": "Algorithm Fragments", "resource_color": Color(0.5, 1.0, 0.5),
		"goal_type": "boss", "goal_value": 1.0, "duration": 120.0, "fail_limit": -1,
		"unlock_requires": "overdrive", "achievement_id": "level12_clear", "badge_label": "ALGORITHM DEFEATED",
		"enemy_low": "res://assets/sprites/lvl12_minion_low.png",
		"enemy_high": "res://assets/sprites/lvl12_minion_high.png",
		"boss_sprite": "res://assets/sprites/lvl12_algorithm.png",
		"boss_hp": 140.0, "missile_rate": 0.55, "boss_flood_lanes": true,
	},
]

static func get_def(id: String) -> Dictionary:
	for d in LIST:
		if d.id == id:
			return d
	return {}

static func index_of(id: String) -> int:
	for i in range(LIST.size()):
		if LIST[i].id == id:
			return i
	return -1
