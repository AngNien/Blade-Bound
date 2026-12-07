## All the content and prices live here, so balancing is easy. Perks, upgrades, talents, blades and achievements are plain dictionaries keyed by id. Autoload.
extends Node


## The highest level a perk can reach.
const MAX_PERK := 10


## Returns the icon texture from [code]Assets/icons[/code], named like [code]perk_shock.svg[/code]. [param kind] is [code]"perk"[/code], [code]"upgrade"[/code], [code]"talent"[/code] or [code]"blade"[/code].
func icon(kind: String, id: String) -> Texture2D:
	return load("res://Assets/icons/%s_%s.svg" % [kind, id])


## The hand-made blade ids in the order they are listed. The full list, with the generated weapons, is [member blade_order].
const LEGACY_BLADE_ORDER := ["aether", "viper", "phantom", "sunburst", "executioner",
	"storm", "frost", "gravity", "twin", "reaper", "detonator"]
## Every hand-made blade by id: [code]name[/code], gold [code]cost[/code], [code]color[/code], [code]desc[/code], and for later blades the [code]rank[/code] needed to buy it. The generated weapons are in [WeaponTable].
const LEGACY_BLADES := {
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

## The hand-made perk ids in the order they are listed. The full list, with the generated perks, is [member perk_order].
const LEGACY_ORDER := ["shock", "edge", "swift", "bounce", "focus", "recover", "chain", "nova",
	"clone", "orbit", "frost", "aegis", "flow", "greed", "scholar",
	"momentum", "critical", "longshot", "ward", "ghost", "meteor", "echo", "siphon", "venom",
	"volatile", "barrier", "magnet", "static", "shards", "boomerang", "chrono"]
## Every hand-made perk by id: its [code]name[/code], [code]desc[/code] and [code]tag[/code] (the family it belongs to, shown on its card). Each perk can be taken up to [constant MAX_PERK] times in a run. The generated perks are in [PerkTable].
## Nothing here raises damage or lowers damage taken: almost everything dies in one hit and you have one health, so every perk changes how you play instead.
const LEGACY_PERKS := {
	"shock": {"name": "BLINK STRIKE", "tag": "SHOCK", "desc": "Your landing shockwave grows"},
	"edge": {"name": "WIDE EDGE", "tag": "BLADE", "desc": "Your blade cuts a wider path"},
	"swift": {"name": "SWIFT STEEL", "tag": "BLADE", "desc": "Your blade flies faster and further"},
	"bounce": {"name": "RICOCHET", "tag": "BLADE", "desc": "+1 wall bounce at levels 1, 4, 7, 10. Range up"},
	"focus": {"name": "TIME DILATION", "tag": "TIME", "desc": "Slow motion lasts 8% longer"},
	"recover": {"name": "QUICK RECOVERY", "tag": "TIME", "desc": "Shorter recharge after a miss"},
	"chain": {"name": "ARC LIGHTNING", "tag": "STORM", "desc": "+5% chance for kills to zap a nearby foe"},
	"nova": {"name": "BLADE NOVA", "tag": "SHOCK", "desc": "Every few kills, a burst around you"},
	"clone": {"name": "SHADOW CLONE", "tag": "BLAST", "desc": "Leave a bomb where you blinked from"},
	"orbit": {"name": "ORBIT DAGGERS", "tag": "SPIRIT", "desc": "Daggers circle you. More at 5 and 9"},
	"frost": {"name": "FROST STEP", "tag": "FROST", "desc": "Landing slows nearby enemies"},
	"aegis": {"name": "VAMPIRIC EDGE", "tag": "GUARD", "desc": "Kills build a shield. Faster each level"},
	"flow": {"name": "FLOW STATE", "tag": "FLOW", "desc": "Your combo lasts longer"},
	"greed": {"name": "GREED", "tag": "FORTUNE", "desc": "+6% gold this run"},
	"scholar": {"name": "SCHOLAR", "tag": "FORTUNE", "desc": "+5% XP this run"},
	"momentum": {"name": "MOMENTUM", "tag": "FLOW", "desc": "Your combo adds blade speed and range"},
	"critical": {"name": "HUNTER'S MARK", "tag": "HUNT", "desc": "Marks a foe. Killing it refunds your throw, refills focus and pays gold"},
	"longshot": {"name": "LONG SHOT", "tag": "SHOCK", "desc": "Long blinks make a bigger shockwave"},
	"ward": {"name": "WARDING PULSE", "tag": "GUARD", "desc": "Landing erases enemy shots further away"},
	"ghost": {"name": "PHASE STEP", "tag": "SPIRIT", "desc": "+8% chance to slip through a shield or interceptor. Not bosses"},
	"meteor": {"name": "FALLING STARS", "tag": "STORM", "desc": "A star strikes a foe now and then"},
	"echo": {"name": "ECHO STRIKE", "tag": "SHOCK", "desc": "+5% chance to repeat the shockwave"},
	"siphon": {"name": "SOUL SIPHON", "tag": "TIME", "desc": "Kills restore more focus"},
	"venom": {"name": "VENOM WAKE", "tag": "VENOM", "desc": "Your path leaves poison, longer per level"},
	"volatile": {"name": "VOLATILE SOULS", "tag": "BLAST", "desc": "+3% chance for kills to explode"},
	"barrier": {"name": "AUTO BARRIER", "tag": "GUARD", "desc": "Restores one shield over time"},
	"magnet": {"name": "GRAVITY WELL", "tag": "VOID", "desc": "Landing pulls nearby foes toward you"},
	"static": {"name": "STATIC CHARGE", "tag": "STORM", "desc": "Landings build charge. When full, lightning hits 3 foes"},
	"shards": {"name": "SPLIT SHOT", "tag": "BLADE", "desc": "Landing fires shards that cut weak foes. More every 2 levels"},
	"boomerang": {"name": "RETURNING EDGE", "tag": "BLADE", "desc": "A ghost blade flies back along your path, cutting weak foes"},
	"chrono": {"name": "STOPWATCH", "tag": "TIME", "desc": "Every few kills, enemies freeze for a moment"},
}

## Both perks need at least this many levels taken since their last fusion before they can fuse.
const FUSE_LEVEL := 4
## Every fused pair adds this many levels to both of its perks, so fusing never makes you weaker.
const FUSE_BONUS := 4
## How many different perks you can hold at once. Perks used up by a fusion free their slot.
const PERK_SLOTS := 8
## The hand-made fusion ids in the order the codex lists them. They have their own code; the generated fusions in [PerkTable] cross-wire their perks instead.
const LEGACY_FUSION_ORDER := ["thunder_echo", "black_ice", "blade_storm", "chain_reaction", "singularity",
	"starfall", "perfect_flow", "bounty_hunter", "spectral", "last_stand", "return_sender",
	"time_fracture", "supercell", "razor_bloom"]
## Every hand-made fusion by id: its [code]name[/code], [code]desc[/code] and the two [code]perks[/code] it joins.
const LEGACY_FUSIONS := {
	"thunder_echo": {"name": "THUNDER ECHO", "perks": ["chain", "echo"],
		"desc": "Echoed shockwaves always zap 2 foes, and every zap jumps to a second foe"},
	"black_ice": {"name": "BLACK ICE", "perks": ["venom", "frost"],
		"desc": "Poison slows foes, and kills slowed foes even with 2 health"},
	"blade_storm": {"name": "BLADE STORM", "perks": ["orbit", "momentum"],
		"desc": "At 10+ combo, orbit daggers circle wider and come back 3 times faster"},
	"chain_reaction": {"name": "CHAIN REACTION", "perks": ["clone", "volatile"],
		"desc": "Foes killed by your bombs always explode"},
	"singularity": {"name": "SINGULARITY", "perks": ["magnet", "shock"],
		"desc": "Gravity Well pulls twice as far and twice as hard, right into your shockwave"},
	"starfall": {"name": "STARFALL", "perks": ["meteor", "nova"],
		"desc": "Every Blade Nova also calls down 3 falling stars"},
	"perfect_flow": {"name": "PERFECT FLOW", "perks": ["flow", "siphon"],
		"desc": "At 10+ combo, aiming uses no focus at all"},
	"bounty_hunter": {"name": "BOUNTY HUNTER", "perks": ["critical", "greed"],
		"desc": "Marks come twice as fast and marked foes pay triple gold and XP"},
	"spectral": {"name": "SPECTRAL RICOCHET", "perks": ["ghost", "bounce"],
		"desc": "After a wall bounce, your blade always slips through the next shield"},
	"last_stand": {"name": "LAST STAND", "perks": ["aegis", "barrier"],
		"desc": "When a shield breaks, a huge blast goes off and time stops for a moment"},
	"return_sender": {"name": "RETURN TO SENDER", "perks": ["boomerang", "ward"],
		"desc": "The returning blade erases shots, and each one it erases zaps a foe"},
	"time_fracture": {"name": "TIME FRACTURE", "perks": ["chrono", "focus"],
		"desc": "Time stops last twice as long, and misses during one cost no recharge"},
	"supercell": {"name": "SUPERCELL", "perks": ["static", "longshot"],
		"desc": "Long blinks fully charge Static at once, and its lightning hits 5 foes"},
	"razor_bloom": {"name": "RAZOR BLOOM", "perks": ["shards", "edge"],
		"desc": "Twice as many shards, and they bounce off the walls"},
}

## Every blade id, hand-made first, then generated, in unlock order. Built when the game starts.
var blade_order: Array = []
## Every blade by id: [code]name[/code], [code]cost[/code], [code]color[/code], [code]desc[/code], [code]rank[/code] and, for generated weapons, [code]trigger[/code], [code]effect[/code], [code]level[/code] and [code]tweak[/code].
var blades := {}
## Every perk id, hand-made first, then generated. Built when the game starts.
var perk_order: Array = []
## Every perk by id: [code]name[/code], [code]tag[/code], [code]desc[/code] (hand-made only; see [method perk_text]) and, for generated perks, [code]trigger[/code] and [code]effect[/code].
var perks := {}
## Every fusion id, hand-made first, then generated.
var fusion_order: Array = []
## Every fusion by id: [code]name[/code], [code]desc[/code] and the two [code]perks[/code] it joins.
var fusions := {}
## For each perk id, the ids of the fusions that use it.
var fusions_by_perk := {}


## Builds [member blades], [member perks] and [member fusions] from the hand-made lists and the generated tables.
func _init() -> void:
	for id in LEGACY_BLADE_ORDER:
		blade_order.append(id)
		blades[id] = LEGACY_BLADES[id]
	for id in WeaponTable.WEAPONS:
		var entry: Dictionary = WeaponTable.WEAPONS[id].duplicate()
		var text := Procs.wire_text(entry["trigger"], entry["effect"], entry["level"])
		var tweak: String = WeaponTable.TWEAKS[entry["tweak"]]
		entry["desc"] = text + (". " + tweak if tweak != "" else "")
		blade_order.append(id)
		blades[id] = entry
	for id in LEGACY_ORDER:
		perk_order.append(id)
		perks[id] = LEGACY_PERKS[id]
	for id in PerkTable.PERKS:
		perk_order.append(id)
		perks[id] = PerkTable.PERKS[id]
	for id in LEGACY_FUSION_ORDER:
		fusion_order.append(id)
		fusions[id] = LEGACY_FUSIONS[id]
	for id in PerkTable.FUSIONS:
		var entry: Dictionary = PerkTable.FUSIONS[id].duplicate()
		var a: Array = Procs.signature(entry["perks"][0])
		var b: Array = Procs.signature(entry["perks"][1])
		entry["desc"] = "%s. %s" % [Procs.wire_text(a[0], b[1], FUSE_LEVEL), Procs.wire_text(b[0], a[1], FUSE_LEVEL)]
		fusion_order.append(id)
		fusions[id] = entry
	for id in perk_order:
		fusions_by_perk[id] = []
	for id in fusion_order:
		for perk_id in fusions[id]["perks"]:
			fusions_by_perk[perk_id].append(id)


## Returns [code]true[/code] if the perk [param id] was made by hand and has its own code.
func is_legacy(id: String) -> bool:
	return LEGACY_PERKS.has(id)


## Returns the description of the perk [param id] at [param level]. Generated perks show their real numbers.
func perk_text(id: String, level: int) -> String:
	if is_legacy(id):
		return LEGACY_PERKS[id]["desc"]
	return Procs.describe(id, level)


## Returns the icon of the perk [param id]: its own for hand-made perks, its effect icon for generated ones.
func perk_icon(id: String) -> Texture2D:
	if is_legacy(id):
		return icon("perk", id)
	return icon("proc", perks[id]["effect"])


## Returns the trigger badge of the perk [param id], or [code]null[/code] for hand-made perks.
func trigger_icon(id: String) -> Texture2D:
	if is_legacy(id):
		return null
	return icon("trigger", perks[id]["trigger"])


## Returns the icon of the fusion [param id]: its own for hand-made fusions, the generic fusion icon otherwise.
func fusion_icon(id: String) -> Texture2D:
	if LEGACY_FUSIONS.has(id):
		return icon("synergy", id)
	return load("res://Assets/icons/fusion.svg")


## Returns the ids of the fusions that use the perk [param perk_id].
func fusions_of(perk_id: String) -> Array:
	return fusions_by_perk.get(perk_id, [])


## Returns the id of the other perk in fusion [param fusion_id], the one that is not [param perk_id].
func partner_of(fusion_id: String, perk_id: String) -> String:
	var pair: Array = fusions[fusion_id]["perks"]
	return pair[1] if pair[0] == perk_id else pair[0]


## Map ids. [code]grid[/code] is the plain arena; the others change how it plays.
const MAP_ORDER := ["grid", "mirror", "pylons", "storm", "portals", "goldzone"]
## Every arena map by id: its [code]name[/code], [code]desc[/code] and the [code]color[/code] the arena grid is tinted with.
const MAPS := {
	"grid": {"name": "NEON GRID", "desc": "The plain arena", "color": Color(1, 1, 1)},
	"mirror": {"name": "MIRROR WALLS", "desc": "The walls give your blade +1 bounce", "color": Color(0.6, 1.6, 1.8)},
	"pylons": {"name": "PYLON FIELD", "desc": "Pylons stop your blade and soak up shots", "color": Color(1.6, 1.2, 0.6)},
	"storm": {"name": "THUNDERSTORM", "desc": "Lightning hits marked spots. It kills foes too", "color": Color(0.8, 1.0, 2.0)},
	"portals": {"name": "RIFT GATES", "desc": "Land in a gate to warp out with a 2nd shockwave", "color": Color(1.6, 0.7, 1.9)},
	"goldzone": {"name": "GOLD RUSH", "desc": "Kills in the gold ring pay double score and gold", "color": Color(1.9, 1.5, 0.5)},
}

## Skin ids in the order the shop lists them. [code]default[/code] uses the blade's own colour.
const SKIN_ORDER := ["default", "crimson", "sakura", "toxic", "glacier", "void", "ghost", "solar", "obsidian", "prism"]
## Every skin by id: its [code]name[/code], gold [code]cost[/code], [code]color[/code] for you, your trail and your blasts, and a [code]desc[/code]. A skin with [code]achievement[/code] must have that achievement unlocked first. [code]rainbow[/code] skins cycle through every colour. Skins are only for looks.
const SKINS := {
	"default": {"name": "BLADE COLOR", "cost": 0, "color": Color(0.2, 0.9, 1.0), "desc": "Takes the colour of your blade"},
	"crimson": {"name": "CRIMSON RONIN", "cost": 800, "color": Color(1.0, 0.2, 0.25), "desc": "Red as a fresh cut"},
	"sakura": {"name": "SAKURA", "cost": 1200, "color": Color(1.0, 0.6, 0.8), "desc": "Soft pink petals"},
	"toxic": {"name": "TOXIC", "cost": 1200, "color": Color(0.6, 1.0, 0.1), "desc": "Glows like a warning sign"},
	"glacier": {"name": "GLACIER", "cost": 1800, "color": Color(0.7, 0.9, 1.0), "desc": "Cold and clean"},
	"void": {"name": "VOID WALKER", "cost": 2500, "color": Color(0.5, 0.2, 1.0), "desc": "A tear in the neon"},
	"ghost": {"name": "GHOST", "cost": 3500, "color": Color(0.95, 0.95, 1.0), "desc": "Pale white light"},
	"solar": {"name": "SOLAR KING", "cost": 0, "achievement": "wave5", "color": Color(1.0, 0.75, 0.1), "desc": "Earned by reaching wave 50"},
	"obsidian": {"name": "OBSIDIAN", "cost": 0, "achievement": "boss3", "color": Color(0.35, 0.3, 0.45), "desc": "Earned by defeating 50 bosses"},
	"prism": {"name": "PRISMATIC", "cost": 9000, "rainbow": true, "color": Color(1, 1, 1), "desc": "Every colour, all the time"},
}

## Curse ids in the order the curse screen lists them.
const CURSE_ORDER := ["swarm", "haste", "elites", "drain", "heavy", "short", "bombs", "glass", "blind", "stingy", "bossrush"]
## Every Endless curse by id: [code]name[/code], [code]desc[/code] and [code]heat[/code]. Each point of heat adds [constant CURSE_SCORE] to the final score and [constant CURSE_GOLD] to the gold.
const CURSES := {
	"swarm": {"name": "SWARM", "heat": 2, "desc": "50% more enemies in each wave"},
	"haste": {"name": "HASTE", "heat": 2, "desc": "Enemies move and attack faster"},
	"elites": {"name": "ELITES", "heat": 3, "desc": "30% of enemies have +1 health"},
	"drain": {"name": "SHORT FOCUS", "heat": 1, "desc": "Slow motion runs out twice as fast"},
	"heavy": {"name": "HEAVY BLADE", "heat": 1, "desc": "Missed throws take longer to recharge"},
	"short": {"name": "SHORT ARM", "heat": 2, "desc": "Throws reach 25% less far"},
	"bombs": {"name": "BOMBARDMENT", "heat": 2, "desc": "Bombs keep falling on you"},
	"glass": {"name": "GLASS", "heat": 3, "desc": "1 health, no starting shields, no Phoenix"},
	"blind": {"name": "BLIND AIM", "heat": 2, "desc": "The aim line only shows the first part of the throw"},
	"stingy": {"name": "STINGY", "heat": 1, "desc": "One less power-up to choose from"},
	"bossrush": {"name": "BOSS RUSH", "heat": 2, "desc": "A boss every 10 waves instead of 15"},
}
## Final score bonus for each point of curse heat.
const CURSE_SCORE := 0.10
## Gold bonus for each point of curse heat.
const CURSE_GOLD := 0.15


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
	{"id": "heat1", "name": "Cursed", "desc": "Reach wave 15 with 3+ heat", "stat": "best_heat", "goal": 3, "gold": 300},
	{"id": "heat2", "name": "Hexed", "desc": "Reach wave 15 with 8+ heat", "stat": "best_heat", "goal": 8, "gold": 1000},
	{"id": "heat3", "name": "Doomed", "desc": "Reach wave 15 with 15+ heat", "stat": "best_heat", "goal": 15, "gold": 3000},
	{"id": "syn1", "name": "Combo Theory", "desc": "Make your first fusion", "stat": "fusions_found", "goal": 1, "gold": 150},
	{"id": "syn2", "name": "Mad Scientist", "desc": "Make 25 different fusions", "stat": "fusions_found", "goal": 25, "gold": 800},
	{"id": "syn3", "name": "Grand Design", "desc": "Make 100 different fusions", "stat": "fusions_found", "goal": 100, "gold": 3000},
	{"id": "run1", "name": "Persistent", "desc": "Play 10 runs", "stat": "runs", "goal": 10, "gold": 100},
	{"id": "run2", "name": "Never Give Up", "desc": "Play 100 runs", "stat": "runs", "goal": 100, "gold": 1000},
]
