## Time Attack mode: score as much as you can before the clock runs out. Kills add time and taking a hit costs time. It is a fair mode, so upgrades are ignored.
extends Mode
class_name TimedMode

## Seconds on the clock when the run starts.
const START_TIME := 45.0
## Most seconds the clock can hold.
const MAX_TIME := 60.0
## Seconds added per kill at the start. It shrinks as the run goes on.
const KILL_TIME := 0.9
## Seconds added per extra enemy in a multi-kill, before scaling.
const MULTI_TIME := 1.0
## Seconds added when a boss is killed.
const BOSS_TIME := 12.0
## Seconds removed when the player takes a fatal hit.
const HIT_PENALTY := 8.0
## After this many seconds, time bonuses are at their smallest.
const BONUS_FADE := 240.0
## Smallest value of the bonus scale (see [method _bonus_scale]), as a fraction.
const MIN_BONUS := 0.25
## Seconds between boss spawns.
const BOSS_EVERY := 60.0

## Seconds left on the clock. The run ends when it reaches 0.
var time_left := START_TIME
## Real seconds since the run started.
var elapsed := 0.0
## Seconds until the next regular enemy may be queued.
var spawn_timer := 0.2
## Seconds until the next boss is queued.
var boss_timer := BOSS_EVERY
## Number of bosses queued so far.
var bosses_sent := 0
## The last whole second for which the low-time warning sound played.
var last_warning := 0


## Sets the mode id to [code]"timed"[/code] and marks it as a fair mode.
func _init() -> void:
	id = "timed"
	fair = true


## Resets the wave, shows the intro banner and sets the music intensity.
func setup() -> void:
	Run.wave = 1
	Run.banner = "TIME ATTACK"
	Run.banner_tip = "Kills add time. Getting hit costs %d seconds" % int(HIT_PENALTY)
	Run.banner_time = 3.0
	Audio.set_intensity(0.2)


## Returns the multiplier for time bonuses: [code]1.0[/code] at the start, falling linearly to [constant MIN_BONUS] after [constant BONUS_FADE] seconds.
func _bonus_scale() -> float:
	return maxf(MIN_BONUS, 1.0 - elapsed / BONUS_FADE)


## Adds [param seconds] to the clock, capped at [constant MAX_TIME].
func _add_time(seconds: float) -> void:
	time_left = minf(MAX_TIME, time_left + seconds)


## Counts the clock down, plays a warning sound in the last 5 seconds and ends the run at 0. The clock uses the real-time delta [param real], so slow motion can't stretch it.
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


## Adds time for a kill: a fixed bonus for a boss, otherwise [constant KILL_TIME] scaled by [method _bonus_scale]. [param enemy] is the killed enemy.
func on_kill(enemy) -> void:
	if enemy.is_boss:
		_add_time(BOSS_TIME)
		Field.effects.text(enemy.position + Vector2(0, 40), "+%d SECONDS" % int(BOSS_TIME), Palette.GOLD, 30)
		Audio.set_boss_music(false)
	else:
		_add_time(KILL_TIME * _bonus_scale())


## Adds bonus time for each kill after the first. [param count] is the number of enemies killed at once.
func on_multi_kill(count: int) -> void:
	_add_time(MULTI_TIME * (count - 1) * _bonus_scale())


## Charges [constant HIT_PENALTY] seconds instead of ending the run, and ends it only if the clock hits 0. Always returns [code]true[/code].
func on_fatal() -> bool:
	time_left -= HIT_PENALTY
	Combat.survive_hit("-%d SECONDS" % int(HIT_PENALTY))
	if time_left <= 0.0:
		time_left = 0.0
		Run.finish(false)
	return true


## Raises the difficulty tier over time, queues a boss every [constant BOSS_EVERY] seconds and keeps a limited number of enemies on screen. [param dt] is the game-time delta.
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


## Returns how many times the boss list has been fully sent.
func boss_cycle() -> int:
	return maxi(bosses_sent - 1, 0) / maxi(Field.waves.bosses.size(), 1)


## Returns the fixed mode name for the wave label.
func hud_wave() -> String:
	return "TIME ATTACK"


## Returns the remaining time as clock text.
func hud_goal() -> String:
	return "TIME  %s" % clock_text(time_left)


## Returns the boss warning text for this mode.
func boss_label() -> String:
	return "BOSS  •  TIME ATTACK"


## Returns the leaderboard entry: just the score.
func online_entry() -> Dictionary:
	return {"mode": "timed", "score": Run.score, "props": {}}


## Updates the best score and best kill count in the save data, and sets [member Run.new_best] if the score is a new record.
func bank() -> void:
	Run.new_best = Run.score > Save.timed_best
	Save.timed_best = maxi(Save.timed_best, Run.score)
	Save.timed_best_kills = maxi(Save.timed_best_kills, Run.kills)


## Fills the end screen with the best score (or test run marker) and the kill count and survival time.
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
