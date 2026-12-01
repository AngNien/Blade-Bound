# Plays one level from story_data.gd.
extends Mode

const WIN_DELAY := 1.4

var level: Dictionary
var chapter := 0
var index := 0
var wave_index := 0
var gap := 0.8
var spawn_timer := 0.6
var time_left := 0.0
var level_kills := 0
var boss_sent := false
var boss_dead := false
var win_timer := -1.0
var stars := 0
var new_stars := 0
var first_clear := false


func _init(level_id: String = "1-1") -> void:
	id = "story"
	index = maxi(Story.index_of(level_id), 0)
	var entry: Dictionary = Story.all_levels()[index]
	level = entry["level"]
	chapter = entry["chapter"]


func setup(game) -> void:
	game.wave = level["tier"]
	# The level's picks are a minimum, not a bonus: it only tops up what the
	# player already starts with (the Head Start talent).
	game.pending_levels = maxi(game.pending_levels, int(level["picks"]))
	time_left = float(level.get("seconds", 0))
	game.banner = level["name"].to_upper()
	game.banner_tip = Story.goal_text(level)
	if level.has("new"):
		var sample = load("res://scenes/enemies/%s.tscn" % level["new"]).instantiate()
		if sample.intro_tip != "":
			game.banner_tip = sample.intro_tip
		sample.free()
	game.banner_time = 3.0
	game.audio.set_intensity(clampf(chapter / 6.0 + 0.2, 0.0, 1.0))


func update(game, dt: float, _real: float) -> void:
	if finished:
		return
	if win_timer >= 0.0:
		game.iframes = 1.0
		win_timer -= dt
		if win_timer < 0.0:
			_win(game)
		return
	match level["goal"]:
		"survive":
			time_left -= dt
			if time_left <= 0.0:
				_goal_reached(game)
		"hunt":
			time_left -= dt
			if level_kills >= int(level["kills"]):
				_goal_reached(game)
			elif time_left <= 0.0:
				game.finish_run(false)
		"boss":
			if boss_dead:
				_goal_reached(game)


func update_waves(game, dt: float) -> void:
	if finished or win_timer >= 0.0:
		return
	if level["goal"] in ["survive", "hunt"]:
		_trickle(game, dt)
		return
	if not _arena_empty(game):
		return
	gap -= dt
	if gap > 0.0:
		return
	gap = 0.8
	var waves: Array = level["waves"]
	if wave_index < waves.size():
		_send_wave(game, waves[wave_index])
		wave_index += 1
		# The level title stays up for the first wave.
		if wave_index > 1:
			game.banner = "WAVE %d / %d" % [wave_index, waves.size()]
			game.banner_tip = ""
			game.banner_time = 1.4
	elif level["goal"] == "clear":
		_goal_reached(game)
	elif not boss_sent:
		boss_sent = true
		var scene: PackedScene = load("res://scenes/bosses/%s.tscn" % level["boss"])
		var sample = scene.instantiate()
		game.show_boss_warning(sample, 0)
		sample.free()
		game.waves.queue(game, scene, 3.0, 0.0)


func on_kill(_game, enemy) -> void:
	level_kills += 1
	if enemy.is_boss:
		boss_dead = true


func _arena_empty(game) -> bool:
	return game.enemies.is_empty() and game.newborn.is_empty() and game.waves.markers.is_empty()


# "crawler:3 gunner:1" -> ["crawler", "crawler", "crawler", "gunner"]
func _parse(text: String) -> Array:
	var names: Array = []
	for part in text.split(" ", false):
		var pair: PackedStringArray = str(part).split(":")
		for i in int(pair[1]):
			names.append(pair[0])
	return names


func _send(game, enemy_name: String, delay: float) -> void:
	var scene: PackedScene = load("res://scenes/enemies/%s.tscn" % enemy_name)
	game.waves.queue(game, scene, delay, float(level.get("elite", 0.0)))


func _send_wave(game, text: String) -> void:
	var names := _parse(text)
	names.shuffle()
	for i in names.size():
		var delay: float = i * 0.15 + (2.2 if i > names.size() / 2 else 0.0)
		_send(game, names[i], delay)


# Keeps the arena filled for survive and hunt levels.
func _trickle(game, dt: float) -> void:
	spawn_timer -= dt
	var present: int = game.enemies.size() + game.waves.markers.size()
	if spawn_timer > 0.0 or present >= int(level["alive"]):
		return
	spawn_timer = 0.3 if present < 3 else 0.9
	var names := _parse(level["pool"])
	_send(game, names[randi() % names.size()], 0.0)


func _goal_reached(game) -> void:
	win_timer = WIN_DELAY
	game.iframes = WIN_DELAY + 1.0
	game.boss_warning_time = 0.0
	game.waves.clear()
	game.clear_threats()
	game.banner = "LEVEL CLEAR"
	game.banner_tip = ""
	game.banner_time = WIN_DELAY
	game.audio.set_boss_music(false)
	game.audio.play("level", 1.3)


func _bonus_met(game, bonus: Array) -> bool:
	var value: int = bonus[1]
	match bonus[0]:
		"time":
			return game.play_time - WIN_DELAY <= value
		"misses":
			return game.run_misses <= value
		"multi":
			return game.run_multis >= value
		_:
			return game.run_best_combo >= value


func _win(game) -> void:
	won = true
	# Bit 1: cleared. Bits 2 and 4: the two bonus stars.
	stars = 1
	var bonus: Array = level["bonus"]
	for i in bonus.size():
		if _bonus_met(game, bonus[i]):
			stars |= 2 << i
	var old: int = game.save.story_mask(level["id"])
	first_clear = old == 0
	new_stars = star_count(stars & ~old)
	if first_clear:
		reward_gold += 40 + 15 * chapter
	reward_gold += new_stars * (25 + 5 * chapter)
	game.finish_run(true)


static func star_count(mask: int) -> int:
	return (mask & 1) + ((mask >> 1) & 1) + ((mask >> 2) & 1)


func bank(game) -> void:
	if not won:
		return
	game.save.story_stars[level["id"]] = game.save.story_mask(level["id"]) | stars
	game.save.gold += reward_gold


func next_level_id() -> String:
	var list := Story.all_levels()
	if index + 1 >= list.size():
		return ""
	return list[index + 1]["level"]["id"]


func hud_wave(_game) -> String:
	return "STAGE %s" % level["id"]


func hud_goal(_game) -> String:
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


func boss_label(_game) -> String:
	return "BOSS  •  CHAPTER %d" % (chapter + 1)


func menu_state() -> String:
	return "story"


func results(game) -> Dictionary:
	var info := super(game)
	info["menu"] = "CHAPTER MAP"
	info["stats"] = "%d kills   •   %d misses   •   best combo %d" % [game.kills, game.run_misses, game.run_best_combo]
	if not won:
		info["score"] = level["id"]
		info["best"] = level["name"]
		if level["goal"] == "hunt" and time_left <= 0.0:
			info["title"] = "TIME UP"
		return info
	info["title"] = "LEVEL CLEAR"
	info["score"] = clock_text(game.play_time - WIN_DELAY)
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
