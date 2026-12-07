## Daily challenge: one run per calendar day. The date picks the blade, two rules, the free power-ups, the enemies in every wave and the bosses, so retries are identical. It is a fair mode, so upgrades are ignored.
extends Mode
class_name DailyMode

## Reaching this wave clears the day: bonus gold (once a day) and streak.
const GOAL_WAVE := 10
## Gold awarded for the first clear of the day.
const CLEAR_GOLD := 150
## A boss wave comes every this many waves.
const BOSS_EVERY := 5
## Seconds between falling bombs while the [code]bombs[/code] rule is active.
const BOMB_EVERY := 6.0

## The rules that make the day harder, as [code]id: [name, description][/code]. Each day uses one.
const HARD_RULES := {
	"swarm": ["SWARM", "Many more enemies in each wave"],
	"elites": ["ELITES", "Many enemies have +1 health"],
	"haste": ["HASTE", "Enemies move and attack faster"],
	"drain": ["SHORT FOCUS", "Slow motion runs out twice as fast"],
	"heavy": ["HEAVY BLADE", "Missed throws take longer to recharge"],
	"short": ["SHORT ARM", "Throws reach 25% less far"],
	"bombs": ["BOMBARDMENT", "Bombs keep falling on you"],
}
## The rules that help the player, as [code]id: [name, description][/code]. Each day uses one.
const HELP_RULES := {
	"guard": ["GUARDED", "Start with 2 shields"],
	"rich": ["GOLD RUSH", "Double gold"],
	"frenzy": ["FRENZY", "Double XP: more power-ups"],
	"bouncy": ["RICOCHET", "The blade bounces 2 more times"],
}

## The day this challenge is for, as a date string. Defaults to today.
var date := ""
## Id of the blade forced for the day.
var blade := "aether"
## The two rule ids of the day: one from [constant HARD_RULES], then one from [constant HELP_RULES].
var rules: Array = []
## Id of the arena map of the day, a key of [constant Data.MAPS]. Never the plain grid.
var map := "mirror"
## Ids of the three power-ups the player starts with.
var start_perks: Array = []
## Order in which the boss scenes appear, as indices into the wave director's boss list.
var boss_order: Array = []
## Number of the current wave, starting at 1 once the first wave is sent.
var daily_wave := 0
## Seconds left in the pause between waves.
var gap := 0.5
## Seconds until the next bomb falls.
var bomb_timer := BOMB_EVERY
## [code]true[/code] if this run cleared the day for the first time.
var first_clear_today := false


## Sets the mode id and derives the day's blade and rules from [param day] (a date string, today if empty).
func _init(day: String = "") -> void:
	id = "daily"
	fair = true
	date = day if day != "" else Time.get_date_string_from_system()
	var rng := _rng("setup")
	blade = Data.blade_order[rng.randi() % Data.blade_order.size()]
	rules = [_pick(rng, HARD_RULES.keys()), _pick(rng, HELP_RULES.keys())]
	map = _pick(_rng("map"), Data.MAP_ORDER.filter(func(id): return id != "grid"))
	var pool: Array = Data.LEGACY_ORDER.duplicate()
	_seeded_shuffle(rng, pool)
	start_perks = pool.slice(0, 3)


## Returns a random number generator seeded from the date and [param label], so it gives the same numbers for the same day and label.
func _rng(label: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("bladebound|%s|%s" % [date, label])
	return rng


## Returns a random element of [param list] using [param rng].
func _pick(rng: RandomNumberGenerator, list: Array):
	return list[rng.randi() % list.size()]


## Shuffles [param list] in place with [param rng] (Fisher-Yates), so the order is repeatable.
func _seeded_shuffle(rng: RandomNumberGenerator, list: Array) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var held = list[i]
		list[i] = list[j]
		list[j] = held


## Returns the [code][name, description][/code] pair for the rule id [param rule].
func rule_text(rule: String) -> Array:
	return HARD_RULES[rule] if HARD_RULES.has(rule) else HELP_RULES[rule]


## Returns [code]true[/code] if the rule [param name] is one of the day's rules.
func has_mod(name: String) -> bool:
	return rules.has(name)


## Returns the day's blade id.
func forced_blade() -> String:
	return blade


## Gives the starting power-ups and shields, and sets the boss order for the day. The first boss is always one of the first four.
func setup() -> void:
	Field.map.set_map(map)
	for perk_id in start_perks:
		Run.perks[perk_id] = Run.perk(perk_id) + 1
	if start_perks.has("aegis"):
		Run.shields += 1
	if has_mod("guard"):
		Run.shields += 2
	var count: int = Field.waves.bosses.size()
	boss_order = range(count)
	var rng := _rng("bosses")
	# The first boss of the day is always one of the first four.
	var early: Array = range(mini(4, count))
	_seeded_shuffle(rng, early)
	_seeded_shuffle(rng, boss_order)
	if not early.is_empty():
		boss_order.erase(early[0])
		boss_order.push_front(early[0])


## Returns a random number generator seeded from the date, the player level and the perks taken, so the same day and choices always offer the same perks.
func choice_rng() -> RandomNumberGenerator:
	return _rng("perks|%d|%d|%d|%d" % [Run.level, Run.pending_levels, Run.perks.size(), Run.fusions.size()])


## Drops a bomb on the player every [constant BOMB_EVERY] seconds while the [code]bombs[/code] rule is active and enemies are present. [param dt] is the game-time delta.
func update(dt: float, _real: float) -> void:
	if not has_mod("bombs") or Field.enemies.is_empty():
		return
	bomb_timer -= dt
	if bomb_timer <= 0.0:
		bomb_timer = BOMB_EVERY
		Field.add_bomb(Field.player.position, 1.3, Tuning.bomb_radius, false)


## Starts the next wave once the arena is empty and the pause has passed, awarding a little gold for the finished wave. [param dt] is the game-time delta.
func update_waves(dt: float) -> void:
	if not Field.enemies.is_empty() or not Field.newborn.is_empty() or not Field.waves.markers.is_empty():
		return
	gap -= dt
	if gap > 0.0:
		return
	gap = 0.7
	if daily_wave > 0:
		Run.gain_gold(3.0 + daily_wave)
	daily_wave += 1
	Run.wave = daily_wave
	Audio.set_intensity(clampf((daily_wave - 1) / 8.0, 0.0, 1.0))
	Run.banner = "WAVE %d" % daily_wave
	Run.banner_tip = ""
	Run.banner_time = 1.6
	if daily_wave == GOAL_WAVE + 1:
		Run.banner_tip = "Day cleared! Now push your score"
		Run.banner_time = 3.0
	_send_wave()


## Queues the enemies of the current wave, or a boss with escorts every [constant BOSS_EVERY] waves. The whole wave is drawn from seeded generators so it is the same on every retry.
func _send_wave() -> void:
	var rng := _rng("wave|%d" % daily_wave)
	var waves = Field.waves
	var elite := 0.0
	if has_mod("elites"):
		elite = 0.3
	elif daily_wave > 12:
		elite = 0.1
	if daily_wave % BOSS_EVERY == 0 and not waves.bosses.is_empty():
		var number: int = daily_wave / BOSS_EVERY - 1
		var scene: PackedScene = waves.bosses[boss_order[number % boss_order.size()]]
		var sample = scene.instantiate()
		Run.show_boss_warning(sample, boss_cycle())
		sample.free()
		waves.queue(scene, 3.0, 0.0, _rng("spawn|%d|boss" % daily_wave))
		for i in mini(number + 1, 4):
			waves.queue(waves.roster[0], 4.0 + i * 0.5, elite, _rng("spawn|%d|%d" % [daily_wave, i]))
		return
	Audio.set_boss_music(false)
	# Enemy types unlock three times faster than in endless mode.
	var open: Array = waves.unlocked_types(daily_wave * 3)
	var count := mini(3 + daily_wave, 16)
	if has_mod("swarm"):
		count = ceili(count * 1.5)
	var limited := 0
	# Draw the whole wave first so spawn positions can't change its content.
	var scenes: Array = []
	for i in count:
		var pick: Dictionary = waves.info[0]
		if not open.is_empty() and rng.randf() < minf(0.65, 0.25 + daily_wave * 0.04):
			pick = open[rng.randi() % open.size()]
		if pick["limited"]:
			limited += 1
			if limited > 1 + daily_wave / 6:
				pick = waves.info[0]
		scenes.append(pick["scene"])
	for i in count:
		var delay: float = i * 0.15 + (2.8 if i > count / 2 else 0.0)
		# Each spawn has its own seed, so one retry-dependent position can't shift the rest.
		waves.queue(scenes[i], delay, elite, _rng("spawn|%d|%d" % [daily_wave, i]))


## Returns how many times the boss order has been completed.
func boss_cycle() -> int:
	if boss_order.is_empty():
		return 0
	return (daily_wave / BOSS_EVERY - 1) / boss_order.size()


## Returns the leaderboard entry. Only [code]day[/code] is sent as a property: the daily board keeps one best score per set of props.
func online_entry() -> Dictionary:
	return {"mode": "daily", "score": Run.score, "props": {"day": date}}


## Saves the day's best score and wave (resetting them on a new day) and, on the first clear of the day, grants [constant CLEAR_GOLD] and updates the streak.
func bank() -> void:
	var save = Save
	if save.daily_date != date:
		save.daily_date = date
		save.daily_best = 0
		save.daily_best_wave = 0
	Run.new_best = Run.score > save.daily_best
	save.daily_best = maxi(save.daily_best, Run.score)
	save.daily_best_wave = maxi(save.daily_best_wave, daily_wave)
	if daily_wave > GOAL_WAVE and save.daily_cleared != date:
		first_clear_today = true
		reward_gold = CLEAR_GOLD
		save.daily_streak = save.streak_for(date) + 1
		save.daily_cleared = date
		save.gold += reward_gold


## Returns the goal label: beat wave [constant GOAL_WAVE], or cleared once it is passed.
func hud_goal() -> String:
	if daily_wave > GOAL_WAVE:
		return "DAILY  •  CLEARED"
	return "DAILY  •  BEAT WAVE %d" % GOAL_WAVE


## Fills the end screen with today's best, the wave reached and the clear or streak detail.
func results() -> Dictionary:
	var info := super()
	if Run.debug_run:
		info["best"] = "TEST RUN"
	elif Run.new_best:
		info["best"] = "NEW BEST TODAY!"
	else:
		info["best"] = "TODAY'S BEST  %d" % Save.daily_best
	info["stats"] = "Wave %d   •   %d kills   •   Level %d" % [daily_wave, Run.kills, Run.level]
	if first_clear_today:
		info["detail"] = "DAILY CLEARED!  Streak: %d" % Save.daily_streak
	elif daily_wave <= GOAL_WAVE:
		info["detail"] = "Beat wave %d to clear today" % GOAL_WAVE
	return info
