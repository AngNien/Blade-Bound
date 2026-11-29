# One challenge per calendar day. The date picks the blade, two rules, the free
# power-ups, the enemies in every wave and the bosses, so retries are the same.
extends Mode

## Reaching this wave clears the day: bonus gold (once a day) and streak.
const GOAL_WAVE := 10
const CLEAR_GOLD := 150
const BOSS_EVERY := 5
const BOMB_EVERY := 6.0

const HARD_RULES := {
	"swarm": ["SWARM", "Many more enemies in each wave"],
	"elites": ["ELITES", "Many enemies have +1 health"],
	"haste": ["HASTE", "Enemies move and attack faster"],
	"drain": ["SHORT FOCUS", "Slow motion runs out twice as fast"],
	"heavy": ["HEAVY BLADE", "Missed throws take longer to recharge"],
	"short": ["SHORT ARM", "Throws reach 25% less far"],
	"bombs": ["BOMBARDMENT", "Bombs keep falling on you"],
}
const HELP_RULES := {
	"guard": ["GUARDED", "Start with 2 shields"],
	"rich": ["GOLD RUSH", "Double gold"],
	"frenzy": ["FRENZY", "Double XP: more power-ups"],
	"bouncy": ["RICOCHET", "The blade bounces 2 more times"],
}

var date := ""
var blade := "aether"
var rules: Array = []
var start_perks: Array = []
var boss_order: Array = []
var daily_wave := 0
var gap := 0.5
var bomb_timer := BOMB_EVERY
var first_clear_today := false


func _init(day: String = "") -> void:
	id = "daily"
	fair = true
	date = day if day != "" else Time.get_date_string_from_system()
	var rng := _rng("setup")
	blade = Data.BLADE_ORDER[rng.randi() % Data.BLADE_ORDER.size()]
	rules = [_pick(rng, HARD_RULES.keys()), _pick(rng, HELP_RULES.keys())]
	var pool: Array = Data.PERK_ORDER.duplicate()
	_seeded_shuffle(rng, pool)
	start_perks = pool.slice(0, 3)


# A random source that gives the same numbers for the same day and label.
func _rng(label: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("bladebound|%s|%s" % [date, label])
	return rng


func _pick(rng: RandomNumberGenerator, list: Array):
	return list[rng.randi() % list.size()]


func _seeded_shuffle(rng: RandomNumberGenerator, list: Array) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var held = list[i]
		list[i] = list[j]
		list[j] = held


func rule_text(rule: String) -> Array:
	return HARD_RULES[rule] if HARD_RULES.has(rule) else HELP_RULES[rule]


func has_mod(name: String) -> bool:
	return rules.has(name)


func forced_blade() -> String:
	return blade


func setup(game) -> void:
	for perk_id in start_perks:
		game.perks[perk_id] = game.perk(perk_id) + 1
	if start_perks.has("aegis"):
		game.shields += 1
	if has_mod("guard"):
		game.shields += 2
	var count: int = game.waves.bosses.size()
	boss_order = range(count)
	var rng := _rng("bosses")
	# The first boss of the day is always one of the first four.
	var early: Array = range(mini(4, count))
	_seeded_shuffle(rng, early)
	_seeded_shuffle(rng, boss_order)
	if not early.is_empty():
		boss_order.erase(early[0])
		boss_order.push_front(early[0])


# The same day and player level always offer the same shuffled order.
func shuffle_pool(game, pool: Array) -> void:
	var rng := _rng("perks|%d|%d" % [game.level, game.pending_levels])
	_seeded_shuffle(rng, pool)


func update(game, dt: float, _real: float) -> void:
	if not has_mod("bombs") or game.enemies.is_empty():
		return
	bomb_timer -= dt
	if bomb_timer <= 0.0:
		bomb_timer = BOMB_EVERY
		game.add_bomb(game.player.position, 1.3, game.bomb_radius, false)


func update_waves(game, dt: float) -> void:
	if not game.enemies.is_empty() or not game.newborn.is_empty() or not game.waves.markers.is_empty():
		return
	gap -= dt
	if gap > 0.0:
		return
	gap = 0.7
	if daily_wave > 0:
		game.gain_gold(3.0 + daily_wave)
	daily_wave += 1
	game.wave = daily_wave
	game.audio.set_intensity(clampf((daily_wave - 1) / 8.0, 0.0, 1.0))
	game.banner = "WAVE %d" % daily_wave
	game.banner_tip = ""
	game.banner_time = 1.6
	if daily_wave == GOAL_WAVE + 1:
		game.banner_tip = "Day cleared! Now push your score"
		game.banner_time = 3.0
	_send_wave(game)


func _send_wave(game) -> void:
	var rng := _rng("wave|%d" % daily_wave)
	var waves = game.waves
	var elite := 0.0
	if has_mod("elites"):
		elite = 0.3
	elif daily_wave > 12:
		elite = 0.1
	if daily_wave % BOSS_EVERY == 0 and not waves.bosses.is_empty():
		var number: int = daily_wave / BOSS_EVERY - 1
		var scene: PackedScene = waves.bosses[boss_order[number % boss_order.size()]]
		var sample = scene.instantiate()
		game.show_boss_warning(sample, boss_cycle(game))
		sample.free()
		waves.queue(game, scene, 3.0, 0.0, _rng("spawn|%d|boss" % daily_wave))
		for i in mini(number + 1, 4):
			waves.queue(game, waves.roster[0], 4.0 + i * 0.5, elite, _rng("spawn|%d|%d" % [daily_wave, i]))
		return
	game.audio.set_boss_music(false)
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
		waves.queue(game, scenes[i], delay, elite, _rng("spawn|%d|%d" % [daily_wave, i]))


func boss_cycle(_game) -> int:
	if boss_order.is_empty():
		return 0
	return (daily_wave / BOSS_EVERY - 1) / boss_order.size()


# Send only "day": the daily board keeps one best score per set of props.
func online_entry(game) -> Dictionary:
	return {"mode": "daily", "score": game.score, "props": {"day": date}}


func bank(game) -> void:
	var save = game.save
	if save.daily_date != date:
		save.daily_date = date
		save.daily_best = 0
		save.daily_best_wave = 0
	game.new_best = game.score > save.daily_best
	save.daily_best = maxi(save.daily_best, game.score)
	save.daily_best_wave = maxi(save.daily_best_wave, daily_wave)
	if daily_wave > GOAL_WAVE and save.daily_cleared != date:
		first_clear_today = true
		reward_gold = CLEAR_GOLD
		save.daily_streak = save.streak_for(date) + 1
		save.daily_cleared = date
		save.gold += reward_gold


func hud_goal(_game) -> String:
	if daily_wave > GOAL_WAVE:
		return "DAILY  •  CLEARED"
	return "DAILY  •  BEAT WAVE %d" % GOAL_WAVE


func results(game) -> Dictionary:
	var info := super(game)
	if game.debug_run:
		info["best"] = "TEST RUN"
	elif game.new_best:
		info["best"] = "NEW BEST TODAY!"
	else:
		info["best"] = "TODAY'S BEST  %d" % game.save.daily_best
	info["stats"] = "Wave %d   •   %d kills   •   Level %d" % [daily_wave, game.kills, game.level]
	if first_clear_today:
		info["detail"] = "DAILY CLEARED!  Streak: %d" % game.save.daily_streak
	elif daily_wave <= GOAL_WAVE:
		info["detail"] = "Beat wave %d to clear today" % GOAL_WAVE
	return info
