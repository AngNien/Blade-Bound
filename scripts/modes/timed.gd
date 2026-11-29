# Time Attack: score as much as you can before the clock runs out.
extends Mode

const START_TIME := 45.0
const MAX_TIME := 60.0
## Seconds added per kill at the start. It shrinks as the run goes on.
const KILL_TIME := 0.9
const MULTI_TIME := 1.0
const BOSS_TIME := 12.0
const HIT_PENALTY := 8.0
## After this many seconds, time bonuses are at their smallest.
const BONUS_FADE := 240.0
const MIN_BONUS := 0.25
const BOSS_EVERY := 60.0

var time_left := START_TIME
var elapsed := 0.0
var spawn_timer := 0.2
var boss_timer := BOSS_EVERY
var bosses_sent := 0
var last_warning := 0


func _init() -> void:
	id = "timed"
	fair = true


func setup(game) -> void:
	game.wave = 1
	game.banner = "TIME ATTACK"
	game.banner_tip = "Kills add time. Getting hit costs %d seconds" % int(HIT_PENALTY)
	game.banner_time = 3.0
	game.audio.set_intensity(0.2)


func _bonus_scale() -> float:
	return maxf(MIN_BONUS, 1.0 - elapsed / BONUS_FADE)


func _add_time(seconds: float) -> void:
	time_left = minf(MAX_TIME, time_left + seconds)


# The clock uses real time, so slow motion can't stretch it.
func update(game, _dt: float, real: float) -> void:
	if finished:
		return
	elapsed += real
	time_left -= real
	var seconds := ceili(time_left)
	if seconds <= 5 and seconds > 0 and seconds != last_warning:
		game.audio.play("block", 1.8)
	last_warning = seconds
	if time_left <= 0.0:
		time_left = 0.0
		game.finish_run(false)


func on_kill(game, enemy) -> void:
	if enemy.is_boss:
		_add_time(BOSS_TIME)
		game.effects.text(enemy.position + Vector2(0, 40), "+%d SECONDS" % int(BOSS_TIME), game.GOLD, 30)
		game.audio.set_boss_music(false)
	else:
		_add_time(KILL_TIME * _bonus_scale())


func on_multi_kill(_game, count: int) -> void:
	_add_time(MULTI_TIME * (count - 1) * _bonus_scale())


func on_fatal(game) -> bool:
	time_left -= HIT_PENALTY
	game.survive_hit("-%d SECONDS" % int(HIT_PENALTY))
	if time_left <= 0.0:
		time_left = 0.0
		game.finish_run(false)
	return true


func update_waves(game, dt: float) -> void:
	var waves = game.waves
	# "game.wave" rises over time: it sets enemy speed and which types appear.
	var tier := 1 + int(elapsed * 0.35)
	if tier != game.wave:
		game.wave = tier
		game.audio.set_intensity(clampf(tier / 20.0 + 0.2, 0.0, 1.0))
	boss_timer -= dt
	if boss_timer <= 0.0 and not waves.bosses.is_empty():
		boss_timer = BOSS_EVERY
		var scene: PackedScene = waves.bosses[bosses_sent % waves.bosses.size()]
		bosses_sent += 1
		var sample = scene.instantiate()
		game.show_boss_warning(sample, boss_cycle(game))
		sample.free()
		waves.queue(game, scene, 3.0, 0.0)
	spawn_timer -= dt
	var present: int = game.enemies.size() + waves.markers.size()
	if spawn_timer > 0.0 or present >= mini(5 + int(elapsed / 14.0), 14):
		return
	spawn_timer = 0.15 if present < 4 else 0.6
	var pick: Dictionary = waves.info[0]
	var open: Array = waves.unlocked_types(tier)
	if not open.is_empty() and randf() < minf(0.55, 0.15 + tier * 0.02):
		pick = open[randi() % open.size()]
	if pick["limited"]:
		var strong := 0
		for e in game.enemies:
			if e.limited_per_wave:
				strong += 1
		if strong > 1 + tier / 15:
			pick = waves.info[0]
	waves.queue(game, pick["scene"], 0.0, 0.1 if tier > 30 else 0.0)


func boss_cycle(game) -> int:
	return maxi(bosses_sent - 1, 0) / maxi(game.waves.bosses.size(), 1)


func hud_wave(_game) -> String:
	return "TIME ATTACK"


func hud_goal(_game) -> String:
	return "TIME  %s" % clock_text(time_left)


func boss_label(_game) -> String:
	return "BOSS  •  TIME ATTACK"


func online_entry(game) -> Dictionary:
	return {"mode": "timed", "score": game.score, "props": {}}


func bank(game) -> void:
	game.new_best = game.score > game.save.timed_best
	game.save.timed_best = maxi(game.save.timed_best, game.score)
	game.save.timed_best_kills = maxi(game.save.timed_best_kills, game.kills)


func results(game) -> Dictionary:
	var info := super(game)
	if finished:
		info["title"] = "TIME UP"
	if game.debug_run:
		info["best"] = "TEST RUN"
	elif game.new_best:
		info["best"] = "NEW BEST!"
	else:
		info["best"] = "BEST  %d" % game.save.timed_best
	info["stats"] = "%d kills   •   lasted %s   •   Level %d" % [game.kills, clock_text(elapsed), game.level]
	return info
