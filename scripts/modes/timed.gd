# Time Attack: score as much as you can before the clock runs out.
extends Mode
class_name TimedMode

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


func setup() -> void:
	Run.wave = 1
	Run.banner = "TIME ATTACK"
	Run.banner_tip = "Kills add time. Getting hit costs %d seconds" % int(HIT_PENALTY)
	Run.banner_time = 3.0
	Audio.set_intensity(0.2)


func _bonus_scale() -> float:
	return maxf(MIN_BONUS, 1.0 - elapsed / BONUS_FADE)


func _add_time(seconds: float) -> void:
	time_left = minf(MAX_TIME, time_left + seconds)


# The clock uses real time, so slow motion can't stretch it.
func update(_dt: float, real: float) -> void:
	if finished:
		return
	elapsed += real
	time_left -= real
	var seconds := ceili(time_left)
	if seconds <= 5 and seconds > 0 and seconds != last_warning:
		Audio.play("block", 1.8)
	last_warning = seconds
	if time_left <= 0.0:
		time_left = 0.0
		Run.finish(false)


func on_kill(enemy) -> void:
	if enemy.is_boss:
		_add_time(BOSS_TIME)
		Field.effects.text(enemy.position + Vector2(0, 40), "+%d SECONDS" % int(BOSS_TIME), Palette.GOLD, 30)
		Audio.set_boss_music(false)
	else:
		_add_time(KILL_TIME * _bonus_scale())


func on_multi_kill(count: int) -> void:
	_add_time(MULTI_TIME * (count - 1) * _bonus_scale())


func on_fatal() -> bool:
	time_left -= HIT_PENALTY
	Combat.survive_hit("-%d SECONDS" % int(HIT_PENALTY))
	if time_left <= 0.0:
		time_left = 0.0
		Run.finish(false)
	return true


func update_waves(dt: float) -> void:
	var waves = Field.waves
	# "Run.wave" rises over time: it sets enemy speed and which types appear.
	var tier := 1 + int(elapsed * 0.35)
	if tier != Run.wave:
		Run.wave = tier
		Audio.set_intensity(clampf(tier / 20.0 + 0.2, 0.0, 1.0))
	boss_timer -= dt
	if boss_timer <= 0.0 and not waves.bosses.is_empty():
		boss_timer = BOSS_EVERY
		var scene: PackedScene = waves.bosses[bosses_sent % waves.bosses.size()]
		bosses_sent += 1
		var sample = scene.instantiate()
		Run.show_boss_warning(sample, boss_cycle())
		sample.free()
		waves.queue(scene, 3.0, 0.0)
	spawn_timer -= dt
	var present: int = Field.enemies.size() + waves.markers.size()
	if spawn_timer > 0.0 or present >= mini(5 + int(elapsed / 14.0), 14):
		return
	spawn_timer = 0.15 if present < 4 else 0.6
	var pick: Dictionary = waves.info[0]
	var open: Array = waves.unlocked_types(tier)
	if not open.is_empty() and randf() < minf(0.55, 0.15 + tier * 0.02):
		pick = open[randi() % open.size()]
	if pick["limited"]:
		var strong := 0
		for e in Field.enemies:
			if e.limited_per_wave:
				strong += 1
		if strong > 1 + tier / 15:
			pick = waves.info[0]
	waves.queue(pick["scene"], 0.0, 0.1 if tier > 30 else 0.0)


func boss_cycle() -> int:
	return maxi(bosses_sent - 1, 0) / maxi(Field.waves.bosses.size(), 1)


func hud_wave() -> String:
	return "TIME ATTACK"


func hud_goal() -> String:
	return "TIME  %s" % clock_text(time_left)


func boss_label() -> String:
	return "BOSS  •  TIME ATTACK"


func online_entry() -> Dictionary:
	return {"mode": "timed", "score": Run.score, "props": {}}


func bank() -> void:
	Run.new_best = Run.score > Save.timed_best
	Save.timed_best = maxi(Save.timed_best, Run.score)
	Save.timed_best_kills = maxi(Save.timed_best_kills, Run.kills)


func results() -> Dictionary:
	var info := super()
	if finished:
		info["title"] = "TIME UP"
	if Run.debug_run:
		info["best"] = "TEST RUN"
	elif Run.new_best:
		info["best"] = "NEW BEST!"
	else:
		info["best"] = "BEST  %d" % Save.timed_best
	info["stats"] = "%d kills   •   lasted %s   •   Level %d" % [Run.kills, clock_text(elapsed), Run.level]
	return info
