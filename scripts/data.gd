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
