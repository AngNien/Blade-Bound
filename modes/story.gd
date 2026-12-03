## Story mode: plays one level from [code]story_data.gd[/code]. A level has a goal (clear waves, survive, hunt kills or beat a boss) and two bonus stars.
extends Mode
class_name StoryMode

## Seconds between reaching the goal and the win screen, during which the player is invulnerable.
const WIN_DELAY := 1.4

## The level entry being played, as defined in [code]story_data.gd[/code].
var level: Dictionary
## Index of the level's chapter, counting from 0.
var chapter := 0
## Position of the level in the play order of all levels.
var index := 0
## Number of waves already sent (for clear and boss levels).
var wave_index := 0
## Seconds left in the pause between waves.
var gap := 0.8
## Seconds until the next trickle spawn (survive and hunt levels).
var spawn_timer := 0.6
## Seconds left for survive and hunt levels.
var time_left := 0.0
## Enemies killed so far in this level.
var level_kills := 0
## [code]true[/code] once the level's boss has been queued.
var boss_sent := false
## [code]true[/code] once the boss has been killed.
var boss_dead := false
## Countdown to the win screen. Negative while the goal has not been reached.
var win_timer := -1.0
## Star bit mask earned in this run: bit 1 for the clear, bits 2 and 4 for the bonuses.
var stars := 0
## Number of stars earned in this run that were not owned before.
var new_stars := 0
## [code]true[/code] if this level had never been cleared before.
var first_clear := false


## Loads the level with id [param level_id] (the first level if unknown) and its chapter.
func _init(level_id: String = "1-1") -> void:
	id = "story"
	index = maxi(Story.index_of(level_id), 0)
	var entry: Dictionary = Story.all_levels()[index]
	level = entry["level"]
	chapter = entry["chapter"]


## Applies the level's start values: tier, free power-up picks, timer, intro banner and the tip of the new enemy, if any.
func setup() -> void:
	Run.wave = level["tier"]
	# The level's picks are a minimum, not a bonus: it only tops up what the
	# player already starts with (the Head Start talent).
	Run.pending_levels = maxi(Run.pending_levels, int(level["picks"]))
	time_left = float(level.get("seconds", 0))
	Run.banner = level["name"].to_upper()
	Run.banner_tip = Story.goal_text(level)
	if level.has("new"):
		var sample = load("res://enemies/%s.tscn" % level["new"]).instantiate()
		if sample.intro_tip != "":
			Run.banner_tip = sample.intro_tip
		sample.free()
	Run.banner_time = 3.0
	Audio.set_intensity(clampf(chapter / 6.0 + 0.2, 0.0, 1.0))


## Checks the level goal each frame and runs the short win countdown once it is reached. [param dt] is the game-time delta.
func update(dt: float, _real: float) -> void:
	if finished:
		return
	if win_timer >= 0.0:
		Run.iframes = 1.0
		win_timer -= dt
		if win_timer < 0.0:
			_win()
		return
	match level["goal"]:
		"survive":
			time_left -= dt
			if time_left <= 0.0:
				_goal_reached()
		"hunt":
			time_left -= dt
			if level_kills >= int(level["kills"]):
				_goal_reached()
			elif time_left <= 0.0:
				Run.finish(false)
		"boss":
			if boss_dead:
				_goal_reached()


## Spawns enemies for the level: a steady trickle for survive and hunt levels, otherwise the scripted waves followed by the boss. [param dt] is the game-time delta.
func update_waves(dt: float) -> void:
	if finished or win_timer >= 0.0:
		return
	if level["goal"] in ["survive", "hunt"]:
		_trickle(dt)
		return
	if not _arena_empty():
		return
	gap -= dt
	if gap > 0.0:
		return
	gap = 0.8
	var waves: Array = level["waves"]
	if wave_index < waves.size():
		_send_wave(waves[wave_index])
		wave_index += 1
		# The level title stays up for the first wave.
		if wave_index > 1:
			Run.banner = "WAVE %d / %d" % [wave_index, waves.size()]
			Run.banner_tip = ""
			Run.banner_time = 1.4
	elif level["goal"] == "clear":
		_goal_reached()
	elif not boss_sent:
		boss_sent = true
		var scene: PackedScene = load("res://bosses/%s.tscn" % level["boss"])
		var sample = scene.instantiate()
		Run.show_boss_warning(sample, 0)
		sample.free()
		Field.waves.queue(scene, 3.0, 0.0)


## Counts the kill and notes when the boss dies. [param enemy] is the killed enemy.
func on_kill(enemy) -> void:
	level_kills += 1
	if enemy.is_boss:
		boss_dead = true


## Returns [code]true[/code] if no enemies are alive, being born or about to spawn.
func _arena_empty() -> bool:
	return Field.enemies.is_empty() and Field.newborn.is_empty() and Field.waves.markers.is_empty()


## Turns wave text into a list of enemy names, e.g. [code]"crawler:3 gunner:1"[/code] gives [code]["crawler", "crawler", "crawler", "gunner"][/code].
func _parse(text: String) -> Array:
	var names: Array = []
	for part in text.split(" ", false):
		var pair: PackedStringArray = str(part).split(":")
		for i in int(pair[1]):
			names.append(pair[0])
	return names


## Queues the enemy file named [param enemy_name] to spawn after [param delay] seconds, using the level's elite chance.
func _send(enemy_name: String, delay: float) -> void:
	var scene: PackedScene = load("res://enemies/%s.tscn" % enemy_name)
	Field.waves.queue(scene, delay, float(level.get("elite", 0.0)))


## Queues all enemies in the wave [param text] in random order, with the second half delayed.
func _send_wave(text: String) -> void:
	var names := _parse(text)
	names.shuffle()
	for i in names.size():
		var delay: float = i * 0.15 + (2.2 if i > names.size() / 2 else 0.0)
		_send(names[i], delay)


## Keeps the arena filled for survive and hunt levels by spawning a random enemy from the level's pool while fewer than the allowed number are present. [param dt] is the game-time delta.
func _trickle(dt: float) -> void:
	spawn_timer -= dt
	var present: int = Field.enemies.size() + Field.waves.markers.size()
	if spawn_timer > 0.0 or present >= int(level["alive"]):
		return
	spawn_timer = 0.3 if present < 3 else 0.9
	var names := _parse(level["pool"])
	_send(names[randi() % names.size()], 0.0)


## Starts the win countdown: clears remaining threats, makes the player invulnerable and shows the level clear banner.
func _goal_reached() -> void:
	win_timer = WIN_DELAY
	Run.iframes = WIN_DELAY + 1.0
	Run.boss_warning_time = 0.0
	Field.waves.clear()
	Field.clear_threats()
	Run.banner = "LEVEL CLEAR"
	Run.banner_tip = ""
	Run.banner_time = WIN_DELAY
	Audio.set_boss_music(false)
	Audio.play("level", 1.3)


## Returns [code]true[/code] if the bonus star condition [param bonus] ([code][kind, value][/code]) was met in this run.
func _bonus_met(bonus: Array) -> bool:
	var value: int = bonus[1]
	match bonus[0]:
		"time":
			return Run.play_time - WIN_DELAY <= value
		"misses":
			return Run.run_misses <= value
		"multi":
			return Run.run_multis >= value
		_:
			return Run.run_best_combo >= value


## Works out the stars and gold earned, then finishes the run as a win. Gold is given for a first clear and for each new star.
func _win() -> void:
	won = true
	# Bit 1: cleared. Bits 2 and 4: the two bonus stars.
	stars = 1
	var bonus: Array = level["bonus"]
	for i in bonus.size():
		if _bonus_met(bonus[i]):
			stars |= 2 << i
	var old: int = Save.story_mask(level["id"])
	first_clear = old == 0
	new_stars = star_count(stars & ~old)
	if first_clear:
		reward_gold += 40 + 15 * chapter
	reward_gold += new_stars * (25 + 5 * chapter)
	Run.finish(true)


## Returns the number of stars set in the bit mask [param mask].
static func star_count(mask: int) -> int:
	return (mask & 1) + ((mask >> 1) & 1) + ((mask >> 2) & 1)


## If the level was won, saves the earned stars and the gold reward.
func bank() -> void:
	if not won:
		return
	Save.story_stars[level["id"]] = Save.story_mask(level["id"]) | stars
	Save.gold += reward_gold


## Returns the id of the following level, or an empty string if this is the last one.
func next_level_id() -> String:
	var list := Story.all_levels()
	if index + 1 >= list.size():
		return ""
	return list[index + 1]["level"]["id"]


## Returns the stage label with the level id.
func hud_wave() -> String:
	return "STAGE %s" % level["id"]


## Returns the goal label for the level's goal type, empty during the win countdown.
func hud_goal() -> String:
	if win_timer >= 0.0:
		return ""
	match level["goal"]:
		"clear":
			return "WAVE %d / %d" % [maxi(wave_index, 1), level["waves"].size()]
		"survive":
			return "SURVIVE  %s" % clock_text(time_left)
		"hunt":
			return "KILLS %d / %d   •   %s" % [mini(level_kills, level["kills"]), level["kills"], clock_text(time_left)]
		_:
			return "DEFEAT THE BOSS" if boss_sent else "CLEAR THE WAY"


## Returns the boss warning text with the chapter number.
func boss_label() -> String:
	return "BOSS  •  CHAPTER %d" % (chapter + 1)


## Returns the chapter map state.
func menu_state() -> String:
	return "story"


## Fills the end screen with the level result, the stars, the bonus star lines and a next level prompt.
func results() -> Dictionary:
	var info := super()
	info["menu"] = "CHAPTER MAP"
	info["stats"] = "%d kills   •   %d misses   •   best combo %d" % [Run.kills, Run.run_misses, Run.run_best_combo]
	if not won:
		info["score"] = level["id"]
		info["best"] = level["name"]
		if level["goal"] == "hunt" and time_left <= 0.0:
			info["title"] = "TIME UP"
		return info
	info["title"] = "LEVEL CLEAR"
	info["score"] = clock_text(Run.play_time - WIN_DELAY)
	info["best"] = "+%d NEW STARS" % new_stars if new_stars > 0 else level["name"]
	info["stars"] = stars
	var lines: Array = []
	var bonus: Array = level["bonus"]
	for i in bonus.size():
		var mark := "DONE" if stars & (2 << i) else "MISSED"
		lines.append("%s:  %s" % [mark, Story.bonus_text(bonus[i])])
	info["detail"] = "\n".join(lines)
	if next_level_id() != "":
		info["retry"] = "NEXT LEVEL"
	return info
