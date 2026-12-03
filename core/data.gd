## All the content and prices live here, so balancing is easy. Perks, upgrades, talents, blades and achievements are plain dictionaries keyed by id. Autoload.
extends Node


## The highest level a perk can reach.
const MAX_PERK := 10


## Returns the icon texture from [code]Assets/icons[/code], named like [code]perk_shock.svg[/code]. [param kind] is [code]"perk"[/code], [code]"upgrade"[/code], [code]"talent"[/code] or [code]"blade"[/code].
func icon(kind: String, id: String) -> Texture2D:
	return load("res://Assets/icons/%s_%s.svg" % [kind, id])


## Blade ids in the order they are listed.
const BLADE_ORDER := ["aether", "viper", "phantom", "sunburst", "executioner",
	"storm", "frost", "gravity", "twin", "reaper", "detonator"]
## Every blade by id: [code]name[/code], gold [code]cost[/code], [code]color[/code], [code]desc[/code], and for later blades the [code]rank[/code] needed to buy it.
const BLADES := {
	"aether": {"name": "AETHER BLADE", "cost": 0, "color": Color(0.2, 0.9, 1.0),
		"desc": "Tap mid-flight to blink early."},
	"viper": {"name": "VIPER FANG", "cost": 600, "color": Color(0.4, 1.0, 0.35),
		"desc": "Leaves a poison trail that kills weak foes."},
	"phantom": {"name": "PHANTOM SHURIKEN", "cost": 1500, "color": Color(0.75, 0.55, 1.0),
		"desc": "Passes 2 shields per throw. +1 ricochet."},
	"sunburst": {"name": "SUNBURST GLAIVE", "cost": 2800, "color": Color(1.0, 0.8, 0.2),
		"desc": "Landing flare erases shots and stuns."},
	"executioner": {"name": "EXECUTIONER'S TOOTH", "cost": 4500, "color": Color(1.0, 0.35, 0.3),
		"desc": "Kills grant speed, range and extra focus."},
	"storm": {"name": "STORM EDGE", "cost": 6000, "rank": 3, "color": Color(0.5, 0.65, 1.0),
		"desc": "Half of your throw kills zap another foe."},
	"frost": {"name": "WINTER'S BITE", "cost": 8000, "rank": 5, "color": Color(0.75, 0.95, 1.0),
		"desc": "Landing freezes nearby enemies."},
	"gravity": {"name": "GRAVITY DAGGER", "cost": 10000, "rank": 8, "color": Color(0.55, 0.3, 1.0),
		"desc": "Landing pulls foes into your shockwave."},
	"twin": {"name": "TWIN FANGS", "cost": 13000, "rank": 11, "color": Color(1.0, 0.45, 0.75),
		"desc": "Two side cuts fan out with each throw."},
	"reaper": {"name": "REAPER SCYTHE", "cost": 16000, "rank": 14, "color": Color(0.85, 0.1, 0.3),
		"desc": "Huge cutting width, but shorter range."},
	"detonator": {"name": "DETONATOR", "cost": 20000, "rank": 18, "color": Color(1.0, 0.55, 0.1),
		"desc": "Every 3rd landing is a giant explosion."},
}

## Perk ids in the order they are listed, and the list the perk screen builds its pool from.
const PERK_ORDER := ["shock", "edge", "swift", "bounce", "focus", "recover", "chain", "nova",
	"clone", "orbit", "frost", "aegis", "flow", "greed", "scholar",
	"momentum", "critical", "longshot", "ward", "ghost", "meteor", "echo", "siphon", "venom",
	"volatile", "barrier"]
## Every perk by id: its [code]name[/code] and [code]desc[/code]. Each perk can be taken up to [constant MAX_PERK] times in a run.
const PERKS := {
	"shock": {"name": "BLINK STRIKE", "desc": "Landing shockwave grows a little"},
	"edge": {"name": "WIDE EDGE", "desc": "Blade cuts slightly wider"},
	"swift": {"name": "SWIFT STEEL", "desc": "A bit more blade speed and range"},
	"bounce": {"name": "RICOCHET", "desc": "+1 bounce at levels 1, 4, 7, 10. Range up"},
	"focus": {"name": "TIME DILATION", "desc": "Slow motion lasts 8% longer"},
	"recover": {"name": "QUICK RECOVERY", "desc": "Shorter recharge after a miss"},
	"chain": {"name": "ARC LIGHTNING", "desc": "+5% chance for kills to zap"},
	"nova": {"name": "BLADE NOVA", "desc": "Every few kills, burst around you"},
	"clone": {"name": "SHADOW CLONE", "desc": "Leave a small bomb when you blink"},
	"orbit": {"name": "ORBIT DAGGERS", "desc": "Daggers circle you. More at 5 and 9"},
	"frost": {"name": "FROST STEP", "desc": "Landing slows nearby enemies"},
	"aegis": {"name": "VAMPIRIC EDGE", "desc": "Kills build a shield. Faster each level"},
	"flow": {"name": "FLOW STATE", "desc": "Combo lasts longer"},
	"greed": {"name": "GREED", "desc": "+6% gold this run"},
	"scholar": {"name": "SCHOLAR", "desc": "+5% XP this run"},
	"momentum": {"name": "MOMENTUM", "desc": "Combo adds blade speed and range"},
	"critical": {"name": "DEEP CUT", "desc": "Wounded tough foes soon lose 1 more health. Faster each level"},
	"longshot": {"name": "LONG SHOT", "desc": "Long blinks make a bigger shockwave"},
	"ward": {"name": "WARDING PULSE", "desc": "Landing erases shots further away"},
	"ghost": {"name": "GHOST STEP", "desc": "Longer invincibility after a hit"},
	"meteor": {"name": "FALLING STARS", "desc": "A star strikes a foe now and then"},
	"echo": {"name": "ECHO STRIKE", "desc": "+5% chance to repeat the shockwave"},
	"siphon": {"name": "SOUL SIPHON", "desc": "Kills restore more focus"},
	"venom": {"name": "VENOM WAKE", "desc": "Your path leaves poison, longer per level"},
	"volatile": {"name": "VOLATILE SOULS", "desc": "+3% chance for kills to explode"},
	"barrier": {"name": "AUTO BARRIER", "desc": "Restores one shield over time"},
}

## Permanent upgrade ids in the order they are listed.
const UPGRADE_ORDER := ["focus", "slow", "vitality", "regen", "recharge", "speed", "reach",
	"recover", "gold", "xp"]
## Permanent upgrades by id: [code]name[/code], [code]desc[/code], [code]max[/code] level, and the price rule [code]base[/code] + [code]step[/code] times levels already owned.
const UPGRADES := {
	"focus": {"name": "Deep Focus", "desc": "+5% focus duration", "max": 20, "base": 60, "step": 35},
	"slow": {"name": "Stillness", "desc": "+5% stronger slow motion", "max": 10, "base": 80, "step": 50},
	"vitality": {"name": "Vitality", "desc": "5 buys = +1 max health", "max": 15, "base": 120, "step": 60},
	"regen": {"name": "Regeneration", "desc": "Heals over time; faster per level", "max": 10, "base": 150, "step": 90},
	"recharge": {"name": "Meditation", "desc": "+5% focus refill", "max": 20, "base": 50, "step": 30},
	"speed": {"name": "Honed Steel", "desc": "+2% blade speed", "max": 15, "base": 50, "step": 30},
	"reach": {"name": "Long Arm", "desc": "+2% throw range", "max": 10, "base": 70, "step": 45},
	"recover": {"name": "Second Wind", "desc": "-2% miss recharge time", "max": 15, "base": 70, "step": 40},
	"gold": {"name": "Treasure Sense", "desc": "+5% gold", "max": 20, "base": 100, "step": 60},
	"xp": {"name": "Insight", "desc": "+3% XP", "max": 15, "base": 90, "step": 50},
}

## Talent ids in the order they are listed. Talents are bought with the points you get from XP ranks.
const TALENT_ORDER := ["reroll", "headstart", "choice", "revive", "ward", "bounty", "wisdom", "chain"]
## Talents by id: [code]name[/code], [code]desc[/code], [code]max[/code] level and talent point [code]cost[/code] per level.
const TALENTS := {
	"reroll": {"name": "Second Thoughts", "desc": "+1 power-up reroll per run", "max": 5, "cost": 1},
	"headstart": {"name": "Head Start", "desc": "+1 free power-up when a run starts", "max": 3, "cost": 2},
	"choice": {"name": "Wider Choice", "desc": "Choose from 4 power-ups", "max": 1, "cost": 4},
	"revive": {"name": "Phoenix", "desc": "Revive once per run", "max": 1, "cost": 6},
	"ward": {"name": "Opening Guard", "desc": "Start each run with +1 shield", "max": 2, "cost": 3},
	"bounty": {"name": "Boss Bounty", "desc": "+10% gold from bosses", "max": 5, "cost": 1},
	"wisdom": {"name": "Wisdom", "desc": "+4% XP", "max": 10, "cost": 1},
	"chain": {"name": "Flow Memory", "desc": "Combo lasts 0.2 s longer", "max": 5, "cost": 1},
}

## Every achievement: [code]id[/code], [code]name[/code], [code]desc[/code], the [code]stat[/code] in [member Save.stats] it tracks, the [code]goal[/code] to reach, and the [code]gold[/code] paid automatically when the goal is reached.
const ACHIEVEMENTS := [
	{"id": "kill1", "name": "First Cut", "desc": "Defeat 1 enemies in total", "stat": "kills", "goal": 1, "gold": 20},
	{"id": "kill2", "name": "Blade Dancer", "desc": "Defeat 100 enemies in total", "stat": "kills", "goal": 100, "gold": 80},
	{"id": "kill3", "name": "Reaper", "desc": "Defeat 1000 enemies in total", "stat": "kills", "goal": 1000, "gold": 300},
	{"id": "kill4", "name": "Legion Breaker", "desc": "Defeat 5000 enemies in total", "stat": "kills", "goal": 5000, "gold": 1000},
	{"id": "kill5", "name": "One-Man Storm", "desc": "Defeat 20000 enemies in total", "stat": "kills", "goal": 20000, "gold": 3000},
	{"id": "wave1", "name": "Getting Started", "desc": "Reach wave 5", "stat": "best_wave", "goal": 5, "gold": 50},
	{"id": "wave2", "name": "Warmed Up", "desc": "Reach wave 10", "stat": "best_wave", "goal": 10, "gold": 100},
	{"id": "wave3", "name": "Survivor", "desc": "Reach wave 20", "stat": "best_wave", "goal": 20, "gold": 250},
	{"id": "wave4", "name": "Veteran", "desc": "Reach wave 35", "stat": "best_wave", "goal": 35, "gold": 500},
	{"id": "wave5", "name": "Halfway Legend", "desc": "Reach wave 50", "stat": "best_wave", "goal": 50, "gold": 1000},
	{"id": "wave6", "name": "Unbroken", "desc": "Reach wave 65", "stat": "best_wave", "goal": 65, "gold": 1500},
	{"id": "wave7", "name": "Mythic", "desc": "Reach wave 80", "stat": "best_wave", "goal": 80, "gold": 2500},
	{"id": "wave8", "name": "Centurion", "desc": "Reach wave 100", "stat": "best_wave", "goal": 100, "gold": 6000},
	{"id": "boss1", "name": "Giant Slayer", "desc": "Defeat 1 bosses in total", "stat": "boss_kills", "goal": 1, "gold": 100},
	{"id": "boss2", "name": "Boss Hunter", "desc": "Defeat 10 bosses in total", "stat": "boss_kills", "goal": 10, "gold": 500},
	{"id": "boss3", "name": "Tyrant Ender", "desc": "Defeat 50 bosses in total", "stat": "boss_kills", "goal": 50, "gold": 2500},
	{"id": "combo1", "name": "On a Roll", "desc": "Reach a 10 combo", "stat": "best_combo", "goal": 10, "gold": 60},
	{"id": "combo2", "name": "Unstoppable", "desc": "Reach a 25 combo", "stat": "best_combo", "goal": 25, "gold": 200},
	{"id": "combo3", "name": "Perfect Flow", "desc": "Reach a 50 combo", "stat": "best_combo", "goal": 50, "gold": 600},
	{"id": "combo4", "name": "Endless Dance", "desc": "Reach a 100 combo", "stat": "best_combo", "goal": 100, "gold": 2000},
	{"id": "multi1", "name": "Two Birds", "desc": "Kill 2 enemies in one throw", "stat": "best_multi", "goal": 2, "gold": 40},
	{"id": "multi2", "name": "Three at Once", "desc": "Kill 3 enemies in one throw", "stat": "best_multi", "goal": 3, "gold": 100},
	{"id": "multi3", "name": "Rampage", "desc": "Kill 5 enemies in one throw", "stat": "best_multi", "goal": 5, "gold": 400},
	{"id": "multi4", "name": "Massacre", "desc": "Kill 8 enemies in one throw", "stat": "best_multi", "goal": 8, "gold": 1200},
	{"id": "blade1", "name": "Collector", "desc": "Own 3 blades", "stat": "blades_owned", "goal": 3, "gold": 200},
	{"id": "blade2", "name": "Armorer", "desc": "Own 6 blades", "stat": "blades_owned", "goal": 6, "gold": 600},
	{"id": "blade3", "name": "Master of Blades", "desc": "Own 11 blades", "stat": "blades_owned", "goal": 11, "gold": 3000},
	{"id": "rank1", "name": "Apprentice", "desc": "Reach rank 5", "stat": "rank", "goal": 5, "gold": 200},
	{"id": "rank2", "name": "Adept", "desc": "Reach rank 15", "stat": "rank", "goal": 15, "gold": 600},
	{"id": "rank3", "name": "Grandmaster", "desc": "Reach rank 30", "stat": "rank", "goal": 30, "gold": 2000},
	{"id": "level1", "name": "Powered Up", "desc": "Reach level 10 in one run", "stat": "best_level", "goal": 10, "gold": 100},
	{"id": "level2", "name": "Overcharged", "desc": "Reach level 30 in one run", "stat": "best_level", "goal": 30, "gold": 500},
	{"id": "level3", "name": "Ascended", "desc": "Reach level 60 in one run", "stat": "best_level", "goal": 60, "gold": 1500},
	{"id": "maxed1", "name": "Specialist", "desc": "Max out 1 power-ups in one run", "stat": "best_maxed", "goal": 1, "gold": 200},
	{"id": "maxed2", "name": "Perfectionist", "desc": "Max out 3 power-ups in one run", "stat": "best_maxed", "goal": 3, "gold": 700},
	{"id": "gold1", "name": "Pocket Money", "desc": "Earn 1000 gold from runs", "stat": "gold_earned", "goal": 1000, "gold": 100},
	{"id": "gold2", "name": "Treasure Hoarder", "desc": "Earn 20000 gold from runs", "stat": "gold_earned", "goal": 20000, "gold": 1000},
	{"id": "run1", "name": "Persistent", "desc": "Play 10 runs", "stat": "runs", "goal": 10, "gold": 100},
	{"id": "run2", "name": "Never Give Up", "desc": "Play 100 runs", "stat": "runs", "goal": 100, "gold": 1000},
]
