# All the content and prices live here, so balancing is easy.
extends RefCounted

const MAX_PERK := 10

const BLADE_ORDER := ["aether", "viper", "phantom", "sunburst", "executioner"]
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
}

const PERK_ORDER := ["shock", "edge", "swift", "bounce", "focus", "recover", "chain", "nova",
	"clone", "orbit", "frost", "aegis", "flow", "greed", "scholar"]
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
}

# Permanent upgrades. Price = base + step * levels already owned.
const UPGRADE_ORDER := ["focus", "slow", "vitality", "regen", "recharge", "speed", "reach",
	"recover", "gold", "xp"]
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

# "wave" is the first wave where the enemy can appear.
const ENEMIES := {
	"crawler": {"r": 20.0, "hp": 1, "points": 10, "xp": 1, "gold": 1, "color": Color(1.0, 0.2, 0.55), "wave": 1, "tip": ""},
	"gunner": {"r": 20.0, "hp": 1, "points": 20, "xp": 2, "gold": 2, "color": Color(0.65, 0.35, 1.0), "wave": 2, "tip": "GUNNER: shoots from range"},
	"dasher": {"r": 19.0, "hp": 1, "points": 20, "xp": 2, "gold": 2, "color": Color(1.0, 0.9, 0.25), "wave": 3, "tip": "DASHER: leave its charge line"},
	"bomber": {"r": 22.0, "hp": 1, "points": 20, "xp": 2, "gold": 2, "color": Color(1.0, 0.55, 0.15), "wave": 4, "tip": "BOMBER: get out of the blast"},
	"splitter": {"r": 26.0, "hp": 1, "points": 25, "xp": 2, "gold": 2, "color": Color(0.35, 1.0, 0.65), "wave": 6, "tip": "SPLITTER: breaks into two"},
	"sentry": {"r": 26.0, "hp": 1, "points": 35, "xp": 3, "gold": 3, "color": Color(1.0, 0.25, 0.35), "wave": 7, "tip": "SENTRY: strike side or back"},
	"brute": {"r": 31.0, "hp": 2, "points": 40, "xp": 3, "gold": 4, "color": Color(0.8, 0.45, 0.35), "wave": 8, "tip": "BRUTE: needs two hits"},
	"miner": {"r": 20.0, "hp": 1, "points": 30, "xp": 3, "gold": 3, "color": Color(0.5, 0.75, 1.0), "wave": 9, "tip": "MINER: cut or blast its mines"},
	"interceptor": {"r": 21.0, "hp": 1, "points": 45, "xp": 4, "gold": 4, "color": Color(0.9, 0.95, 1.0), "wave": 11, "tip": "INTERCEPTOR: bait its laser first"},
	"sniper": {"r": 19.0, "hp": 1, "points": 40, "xp": 3, "gold": 4, "color": Color(1.0, 0.45, 0.9), "wave": 12, "tip": "SNIPER: move before it fires"},
	"mini": {"r": 13.0, "hp": 1, "points": 5, "xp": 0, "gold": 0, "color": Color(0.35, 1.0, 0.65), "wave": 999, "tip": ""},
	"node": {"r": 18.0, "hp": 1, "points": 20, "xp": 1, "gold": 1, "color": Color(0.6, 1.0, 0.3), "wave": 999, "tip": ""},
}

# One boss every 5th wave, in this order, then the cycle repeats with more health.
const BOSS_ORDER := ["warden", "ronin", "hive", "prism"]
const BOSSES := {
	"warden": {"name": "THE WARDEN", "r": 56.0, "hp": 6, "color": Color(1.0, 0.2, 0.55), "tip": "Slip between the bullet rings"},
	"ronin": {"name": "CRIMSON RONIN", "r": 42.0, "hp": 5, "color": Color(1.0, 0.25, 0.2), "tip": "Only open while resting after a dash"},
	"hive": {"name": "HIVE MOTHER", "r": 60.0, "hp": 6, "color": Color(0.55, 1.0, 0.3), "tip": "Break the nodes to expose the core"},
	"prism": {"name": "THE PRISM", "r": 46.0, "hp": 7, "color": Color(0.5, 0.8, 1.0), "tip": "It flees when hit. Weave the spiral"},
}
