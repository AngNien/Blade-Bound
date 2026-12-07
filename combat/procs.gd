## The engine behind the generated perks and the fusions. Every generated perk is a trigger (something you do, like a kill or a landing) and an effect (something that happens, like a shockwave or a shield). A fusion cross-wires two perks: the trigger of each one also fires the effect of the other.
## Game code calls [method fire] where a trigger happens. The list of live wires is rebuilt by [method rebuild] whenever perks or fusions change, so firing a trigger is cheap.
## Nothing here raises damage or lowers damage taken: almost everything dies in one hit and you have one health, so every effect changes the fight instead.
class_name Procs


## Every trigger by id: [code]text[/code] is the start of its description (it takes a verb in the singular, like "Landing slows..."), [code]short[/code] for badges, [code]rarity[/code] from 1 (happens all the time) to 3 (rare), and [code]quiet[/code] if it happens when no foe may be near, so it only gets utility effects.
const TRIGGERS := {
	"kill": {"text": "Each kill", "short": "KILL", "rarity": 1},
	"land": {"text": "Landing", "short": "LAND", "rarity": 1},
	"throw": {"text": "Throwing", "short": "THROW", "rarity": 1},
	"aim": {"text": "Aiming", "short": "AIM", "rarity": 1},
	"first": {"text": "The first kill of a throw", "short": "FIRST", "rarity": 1},
	"bounce": {"text": "Each wall bounce", "short": "BOUNCE", "rarity": 2},
	"miss": {"text": "A miss", "short": "MISS", "rarity": 2},
	"graze": {"text": "Landing near a foe or shot", "short": "GRAZE", "rarity": 2},
	"combo10": {"text": "Every 10 combo", "short": "COMBO", "rarity": 2},
	"long": {"text": "A long blink", "short": "LONG", "rarity": 2},
	"elite": {"text": "Killing a tough foe", "short": "TOUGH", "rarity": 2},
	"timer": {"text": "", "short": "TIMER", "rarity": 2},
	"multi": {"text": "A multi-kill", "short": "MULTI", "rarity": 3},
	"boss_hit": {"text": "Hitting a boss", "short": "BOSS", "rarity": 3},
	"shield": {"text": "A broken shield", "short": "SHIELD", "rarity": 3},
	"wave": {"text": "Each new wave", "short": "WAVE", "rarity": 3, "quiet": true},
	"clear": {"text": "Clearing the arena", "short": "CLEAR", "rarity": 3, "quiet": true},
	"levelup": {"text": "Leveling up", "short": "LEVEL", "rarity": 3, "quiet": true},
}

## Every effect by id: [code]inf[/code] and [code]third[/code] for descriptions ("cause a shockwave" and "causes a shockwave") and [code]power[/code] from 1 (small) to 4 (very strong). Strong effects fire less often.
const EFFECTS := {
	"shock": {"inf": "cause a shockwave", "third": "causes a shockwave", "power": 2},
	"zap": {"inf": "zap a nearby foe", "third": "zaps a nearby foe", "power": 2},
	"bomb": {"inf": "drop a bomb", "third": "drops a bomb", "power": 3},
	"shards": {"inf": "fire shards", "third": "fires shards", "power": 2},
	"pull": {"inf": "pull foes in", "third": "pulls foes in", "power": 2},
	"push": {"inf": "blow foes back", "third": "blows foes back", "power": 1},
	"slow": {"inf": "slow nearby enemies", "third": "slows nearby enemies", "power": 2},
	"freeze": {"inf": "stop time briefly", "third": "stops time briefly", "power": 4},
	"shield": {"inf": "gain a shield (max 2)", "third": "gives a shield (max 2)", "power": 4},
	"focus": {"inf": "refill some focus", "third": "refills some focus", "power": 1},
	"refund": {"inf": "reset your recharge", "third": "resets your recharge", "power": 3},
	"gold": {"inf": "gain some gold", "third": "gives some gold", "power": 1},
	"xp": {"inf": "gain some XP", "third": "gives some XP", "power": 1},
	"star": {"inf": "call down a falling star", "third": "calls down a falling star", "power": 3},
	"erase": {"inf": "erase nearby shots", "third": "erases nearby shots", "power": 2},
	"iframes": {"inf": "gain a moment of safety", "third": "gives a moment of safety", "power": 2},
	"combo": {"inf": "gain +1 combo", "third": "adds +1 combo", "power": 1},
	"nova": {"inf": "burst into a nova", "third": "bursts into a nova", "power": 3},
	"mark": {"inf": "mark the nearest foe", "third": "marks the nearest foe", "power": 2},
	"ghost": {"inf": "slip through the next shield", "third": "lets your blade slip through the next shield", "power": 2},
	"speed": {"inf": "gain a burst of speed", "third": "gives a burst of speed", "power": 1},
}

## Chance at level 1 for a trigger of rarity 1 to 3 (rows) to fire an effect of power 1 to 4 (columns).
const CHANCE := [[0.25, 0.10, 0.06, 0.02], [0.6, 0.35, 0.2, 0.08], [1.0, 0.8, 0.6, 0.3]]
## Seconds between timer procs at level 1 for an effect of power 1 to 4.
const INTERVAL := [6.0, 9.0, 12.0, 30.0]
## A proc can set off other procs (a shockwave kills, the kill fires a bomb...), but only this deep.
const MAX_DEPTH := 3
## Proc shields never take you above this many shields.
const SHIELD_CAP := 2

## The live wires: a list of dictionaries with [code]trigger[/code], [code]effect[/code], [code]level[/code], [code]source[/code] (the perk or fusion id) and, for timers, [code]time[/code] (seconds until it fires).
static var wires: Array = []
## Wires grouped by trigger id, for quick lookups.
static var by_trigger := {}
## How deep the current chain of procs is.
static var depth := 0


## Returns the [code][trigger, effect][/code] pair of the perk [param id], or an empty array for a perk that has none.
static func signature(id: String) -> Array:
	if PerkTable.PERKS.has(id):
		return [PerkTable.PERKS[id]["trigger"], PerkTable.PERKS[id]["effect"]]
	return PerkTable.LEGACY_SIGNATURES.get(id, [])


## Returns the chance from 0.0 to 1.0 that [param trigger] fires [param effect] at perk level [param level].
static func chance(trigger: String, effect: String, level: int) -> float:
	var base: float = CHANCE[TRIGGERS[trigger]["rarity"] - 1][EFFECTS[effect]["power"] - 1]
	return minf(1.0, base * (1.0 + 0.15 * (level - 1)))


## Returns the seconds between procs for a timer perk with [param effect] at [param level].
static func interval(effect: String, level: int) -> float:
	return INTERVAL[EFFECTS[effect]["power"] - 1] * (1.0 - 0.05 * (level - 1))


## Returns the description of one wire in the style of the hand-made perks, like "Landing slows nearby enemies" or "Each kill has a 12% chance to drop a bomb". [param level] is at least 1.
static func wire_text(trigger: String, effect: String, level: int) -> String:
	level = maxi(level, 1)
	if trigger == "timer":
		return "Every %d seconds you %s" % [roundi(interval(effect, level)), EFFECTS[effect]["inf"]]
	var odds := chance(trigger, effect, level)
	if odds >= 1.0:
		return "%s %s" % [TRIGGERS[trigger]["text"], EFFECTS[effect]["third"]]
	return "%s has a %d%% chance to %s" % [TRIGGERS[trigger]["text"], roundi(odds * 100.0), EFFECTS[effect]["inf"]]


## Returns the description of the generated perk [param id] at [param level] (the next level on a perk card).
static func describe(id: String, level: int) -> String:
	var sig := signature(id)
	return wire_text(sig[0], sig[1], level)


## Rebuilds [member wires] from the perks and fusions of the run. Timer wires keep their countdown when they survive the rebuild.
static func rebuild() -> void:
	var old := {}
	for wire in wires:
		old["%s|%s|%s" % [wire.source, wire.trigger, wire.effect]] = wire.get("time", 0.0)
	wires.clear()
	var weapon: Dictionary = Data.blades[Stats.blade_id()]
	if weapon.has("trigger"):
		_add(weapon["trigger"], weapon["effect"], weapon["level"], "weapon", old)
	for id in Run.perks:
		if PerkTable.PERKS.has(id) and Run.perk(id) > 0:
			var p: Dictionary = PerkTable.PERKS[id]
			_add(p["trigger"], p["effect"], Run.perk(id), id, old)
	for fusion_id in Run.fusions:
		if not PerkTable.FUSIONS.has(fusion_id):
			continue  # The hand-made fusions keep their own code.
		var pair: Array = PerkTable.FUSIONS[fusion_id]["perks"]
		var a := signature(pair[0])
		var b := signature(pair[1])
		_add(a[0], b[1], Run.perk(pair[1]), fusion_id, old)
		_add(b[0], a[1], Run.perk(pair[0]), fusion_id, old)
	by_trigger.clear()
	for wire in wires:
		if not by_trigger.has(wire.trigger):
			by_trigger[wire.trigger] = []
		by_trigger[wire.trigger].append(wire)


## Adds one wire. [param old] holds the timer countdowns from before the rebuild.
static func _add(trigger: String, effect: String, level: int, source: String, old: Dictionary) -> void:
	var wire := {"trigger": trigger, "effect": effect, "level": maxi(level, 1), "source": source}
	if trigger == "timer":
		wire["time"] = old.get("%s|%s|%s" % [source, trigger, effect], interval(effect, wire.level))
	wires.append(wire)


## Clears every wire. Called when a run starts.
static func reset() -> void:
	wires.clear()
	by_trigger.clear()
	depth = 0


## Fires the trigger [param trigger] at [param at]: each wire listening to it rolls its chance and runs its effect there.
static func fire(trigger: String, at: Vector2) -> void:
	if not by_trigger.has(trigger) or depth >= MAX_DEPTH or Run.state != "play":
		return
	depth += 1
	for wire in by_trigger[trigger]:
		if randf() < chance(trigger, wire.effect, wire.level):
			run_effect(wire.effect, wire.level, at)
	depth -= 1


## Counts the timer wires down by [param dt] seconds and fires those that are due, at the player.
static func tick(dt: float) -> void:
	if not by_trigger.has("timer"):
		return
	for wire in by_trigger["timer"]:
		wire.time -= dt
		if wire.time > 0.0:
			continue
		wire.time = interval(wire.effect, wire.level)
		if EFFECTS[wire.effect]["power"] >= 2 and Field.enemies.is_empty():
			wire.time = 1.0  # Waits for foes instead of wasting itself.
			continue
		depth += 1
		run_effect(wire.effect, wire.level, Field.player.position)
		depth -= 1


## Runs [param effect] at strength [param level] at the point [param at].
static func run_effect(effect: String, level: int, at: Vector2) -> void:
	match effect:
		"shock":
			var reach := 80.0 + 6.0 * level
			Field.effects.ring(at, reach, Palette.CYAN, 0.25)
			Run.attack_id += 1
			Combat.strike(at, reach, Run.attack_id, true)
		"zap":
			for i in 1 + level / 5:
				Combat.zap(at)
		"bomb":
			Field.add_bomb(at, 0.35, 55.0 + 4.0 * level, true)
		"shards":
			_shards(at, 3 + level / 3, 220.0 + 8.0 * level)
		"pull":
			_move_foes(at, 190.0 + 8.0 * level, -(50.0 + 5.0 * level))
			Field.effects.ring(at, 190.0 + 8.0 * level, Palette.VIOLET, 0.3)
		"push":
			_move_foes(at, 170.0 + 8.0 * level, 80.0 + 7.0 * level)
			Field.effects.ring(at, 170.0 + 8.0 * level, Color.WHITE, 0.3)
		"slow":
			var reach := 150.0 + 9.0 * level
			for e in Field.enemies:
				if not e.dead and e.position.distance_to(at) < reach:
					e.slow_time = maxf(e.slow_time, 0.8 + 0.15 * level)
			Field.effects.ring(at, reach, Color(0.7, 0.95, 1.0), 0.3)
		"freeze":
			Combat.stop_time(0.5 + 0.1 * level)
		"shield":
			if Run.shields < SHIELD_CAP:
				Run.shields += 1
				Field.effects.text(Field.player.position + Vector2(0, -50), "+SHIELD", Palette.GOLD, 26)
		"focus":
			Run.focus = minf(1.0, Run.focus + 0.08 + 0.02 * level)
		"refund":
			Run.cooldown = 0.0
			Run.miss_streak = 0
			Field.effects.text(Field.player.position + Vector2(0, -44), "READY", Palette.CYAN, 22)
		"gold":
			Run.gain_gold(1.0 + 0.5 * level)
		"xp":
			Run.gain_xp(1.0 + 0.4 * level)
		"star":
			Battle.falling_star()
		"erase":
			var reach := 140.0 + 12.0 * level
			for shot in Field.bullets:
				if shot.position.distance_to(at) < reach:
					shot.dead = true
			Field.effects.ring(at, reach, Palette.PINK, 0.25)
		"iframes":
			Run.iframes = maxf(Run.iframes, 0.35 + 0.05 * level)
		"combo":
			Run.combo += 1
			Run.combo_timer = Run.combo_time()
			Run.run_best_combo = maxi(Run.run_best_combo, Run.combo)
		"nova":
			var reach := 120.0 + 7.0 * level
			var here: Vector2 = Field.player.position
			Field.effects.ring(here, reach, Palette.VIOLET, 0.4)
			Run.attack_id += 1
			Combat.strike(here, reach, Run.attack_id, false)
		"mark":
			_mark_near(at)
		"ghost":
			Run.phase_bank = mini(Run.phase_bank + 1, 3)
		"speed":
			Run.boost = maxf(Run.boost, 0.8 + 0.12 * level)


## Moves the pushable non-boss foes within [param reach] of [param at] by [param amount] pixels: away from it if positive, toward it if negative. Pushed foes are stunned briefly.
static func _move_foes(at: Vector2, reach: float, amount: float) -> void:
	for e in Field.enemies:
		if e.dead or e.is_boss or not e.pushable:
			continue
		var gap: float = e.position.distance_to(at)
		if gap >= reach:
			continue
		if amount < 0.0:
			e.position = e.position.move_toward(at, minf(-amount, maxf(gap - 8.0, 0.0)))
		else:
			e.position = Arena.inside(e.position + (e.position - at).normalized() * amount)
			e.stun = maxf(e.stun, 0.3)


## Fires [param count] shards from [param at], each a straight cut of [param length] pixels that kills foes with 1 HP. Shields stop them.
static func _shards(at: Vector2, count: int, length: float) -> void:
	Run.attack_id += 1
	var id := Run.attack_id
	var offset := randf() * TAU
	for i in count:
		var dir := Vector2.from_angle(offset + TAU * i / count)
		var line := Thrower.build_path(at, dir, length, 0)
		if line.size() < 2:
			continue
		var from: Vector2 = line[0]
		var to: Vector2 = line[1]
		Field.effects.slash(from, to, Stats.trail_color(), 3.0, 0.18)
		for e in Field.enemies:
			if e.dead or e.hit_id == id or e.hp > 1 or e.only_blade() or e.blocks_attack(-dir):
				continue
			var near := Geometry2D.get_closest_point_to_segment(e.position, from, to)
			if near.distance_to(e.position) <= e.radius + 8.0:
				Combat.damage(e, id)


## Marks the living foe closest to [param at] for Hunter's Mark, unless a foe is already marked. Bosses and blade-only foes are never marked.
static func _mark_near(at: Vector2) -> void:
	if Run.mark_target != null and is_instance_valid(Run.mark_target) and not Run.mark_target.dead:
		return
	var best = null
	var closest := INF
	for e in Field.enemies:
		if e.dead or e.is_boss or e.only_blade():
			continue
		var gap: float = e.position.distance_to(at)
		if gap < closest:
			closest = gap
			best = e
	if best != null:
		Run.mark_target = best
		Field.effects.text(best.position + Vector2(0, -80), "MARKED", Palette.GOLD, 24)
