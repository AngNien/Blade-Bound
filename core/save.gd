# The player's save: gold, upgrades, settings, stars and records. It is an autoload,
# so anything can use Save.gold or Save.write(). It loads itself at startup.
extends Node
const PATH := "user://save.json"
const OLD_PATH := "user://best.save"
# Save protection: new data goes to TEMP_PATH first, and the save before it is
# kept at BACKUP_PATH. A save that can't be read is set aside, not deleted.
const TEMP_PATH := "user://save.json.tmp"
const BACKUP_PATH := "user://save.backup.json"
const DAMAGED_PATH := "user://save.damaged.json"

# What read() had to do: "", "restored" or "lost". game.gd tells the player.
var recovery := ""
var gold := 0
var best := 0
var best_wave := 0
var equipped := "aether"
var owned: Array = ["aether"]
var upgrades := {}
var sfx := true
var music := false
# Other settings. Amounts are multipliers: 1.0 is 100%.
const SETTING_DEFAULTS := {"sfx": true, "music": false, "sfx_volume": 1.0, "music_volume": 1.0,
	"shake_amount": 1.0, "flashes": true, "score_numbers": true,
	"aim_sensitivity": 1.0, "aim_rotation": 1.0, "show_fps": false}
var sfx_volume := 1.0
var music_volume := 1.0
var shake_amount := 1.0
var flashes := true
var score_numbers := true
var aim_sensitivity := 1.0
var aim_rotation := 1.0
var show_fps := false
var lifetime_xp := 0
var talents := {}
var stats := {}
var unlocked: Array = []
# Perks you have picked at least once. The codex reveals their effect.
var discovered_perks: Array = []
# Story: level id -> star bits. See modes/story.gd.
var story_stars := {}
var daily_date := ""
var daily_best := 0
var daily_best_wave := 0
var daily_cleared := ""
var daily_streak := 0
var timed_best := 0
var timed_best_kills := 0


func story_mask(id: String) -> int:
	return int(story_stars.get(id, 0))


# The streak that is still alive on "day": cleared that day or the day before.
func streak_for(day: String) -> int:
	var yesterday := Time.get_date_string_from_unix_time(
		Time.get_unix_time_from_datetime_string(day) - 86400)
	if daily_cleared == day or daily_cleared == yesterday:
		return daily_streak
	return 0


func level_of(id: String) -> int:
	return int(upgrades.get(id, 0))


func price_of(id: String) -> int:
	var info: Dictionary = Data.UPGRADES[id]
	return int(info["base"]) + int(info["step"]) * level_of(id)


func buy_upgrade(id: String) -> bool:
	if level_of(id) >= int(Data.UPGRADES[id]["max"]) or gold < price_of(id):
		return false
	gold -= price_of(id)
	upgrades[id] = level_of(id) + 1
	write()
	return true


# ---- XP ranks: all XP from every run counts. Each rank gives 1 talent point.

func rank_cost(index: int) -> int:
	return 60 + 30 * index


func rank() -> int:
	var left := lifetime_xp
	var result := 0
	while left >= rank_cost(result):
		left -= rank_cost(result)
		result += 1
	return result


# XP collected toward the next rank.
func rank_progress() -> int:
	var left := lifetime_xp
	var result := 0
	while left >= rank_cost(result):
		left -= rank_cost(result)
		result += 1
	return left


func talent(id: String) -> int:
	return int(talents.get(id, 0))


func points_free() -> int:
	var spent := 0
	for id in Data.TALENT_ORDER:
		spent += talent(id) * int(Data.TALENTS[id]["cost"])
	return rank() - spent


func buy_talent(id: String) -> bool:
	var info: Dictionary = Data.TALENTS[id]
	if talent(id) >= int(info["max"]) or points_free() < int(info["cost"]):
		return false
	talents[id] = talent(id) + 1
	write()
	return true


# ---- achievements

func stat(id: String) -> int:
	return int(stats.get(id, 0))


func stat_add(id: String, amount: int) -> void:
	stats[id] = stat(id) + amount


func stat_max(id: String, value: int) -> void:
	stats[id] = maxi(stat(id), value)


# Unlocks everything whose goal is met, pays the gold and returns the new ones.
func collect_achievements() -> Array:
	stat_max("rank", rank())
	stat_max("blades_owned", owned.size())
	stat_max("best_wave", best_wave)
	var fresh: Array = []
	for entry in Data.ACHIEVEMENTS:
		if not unlocked.has(entry["id"]) and stat(entry["stat"]) >= int(entry["goal"]):
			unlocked.append(entry["id"])
			gold += int(entry["gold"])
			fresh.append(entry)
	if not fresh.is_empty():
		write()
	return fresh


# Buys the blade if needed, then equips it.
func choose_blade(id: String) -> bool:
	if not owned.has(id):
		var cost: int = Data.BLADES[id]["cost"]
		if gold < cost or rank() < int(Data.BLADES[id].get("rank", 0)):
			return false
		gold -= cost
		owned.append(id)
	equipped = id
	write()
	return true


# The contents of a save file, or an empty Dictionary if it can't be used.
func _load_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		return {}
	if typeof(json.data) != TYPE_DICTIONARY or not json.data.has("gold"):
		return {}
	return json.data


# Finds the newest usable copy and puts it back in place if needed.
func _load_newest() -> Dictionary:
	var data := _load_file(PATH)
	if not data.is_empty():
		return data
	var damaged := FileAccess.file_exists(PATH)
	if damaged:
		DirAccess.copy_absolute(PATH, DAMAGED_PATH)
	# A complete temp file is newer than the backup: saving stopped just
	# before it could take the main file's place.
	data = _load_file(TEMP_PATH)
	if not data.is_empty():
		DirAccess.rename_absolute(TEMP_PATH, PATH)
		recovery = "restored"
		return data
	data = _load_file(BACKUP_PATH)
	if not data.is_empty():
		DirAccess.copy_absolute(BACKUP_PATH, PATH)
		recovery = "restored"
		return data
	if damaged:
		recovery = "lost"
	return {}


func _ready() -> void:
	read()
	# Pays any achievements your existing save already earned.
	collect_achievements()


func read() -> void:
	var parsed := _load_newest()
	if parsed.is_empty():
		# Keep the best score from the first prototype.
		if not FileAccess.file_exists(PATH) and FileAccess.file_exists(OLD_PATH):
			var old := FileAccess.open(OLD_PATH, FileAccess.READ)
			if old:
				best = old.get_32()
		return
	gold = int(parsed.get("gold", 0))
	best = int(parsed.get("best", 0))
	best_wave = int(parsed.get("best_wave", 0))
	owned = parsed.get("owned", ["aether"])
	equipped = str(parsed.get("equipped", "aether"))
	if not Data.BLADES.has(equipped):
		equipped = "aether"
	upgrades = parsed.get("upgrades", {})
	sfx = bool(parsed.get("sfx", true))
	music = bool(parsed.get("music", false))
	sfx_volume = clampf(float(parsed.get("sfx_volume", 1.0)), 0.0, 1.0)
	music_volume = clampf(float(parsed.get("music_volume", 1.0)), 0.0, 1.0)
	shake_amount = clampf(float(parsed.get("shake_amount", 1.0)), 0.0, 1.0)
	flashes = bool(parsed.get("flashes", true))
	score_numbers = bool(parsed.get("score_numbers", true))
	aim_sensitivity = clampf(float(parsed.get("aim_sensitivity", 1.0)), 0.6, 1.6)
	aim_rotation = clampf(float(parsed.get("aim_rotation", 1.0)), 0.5, 2.0)
	show_fps = bool(parsed.get("show_fps", false))
	lifetime_xp = int(parsed.get("lifetime_xp", 0))
	talents = parsed.get("talents", {})
	stats = parsed.get("stats", {})
	unlocked = parsed.get("unlocked", [])
	discovered_perks = parsed.get("discovered_perks", [])
	story_stars = parsed.get("story_stars", {})
	daily_date = str(parsed.get("daily_date", ""))
	daily_best = int(parsed.get("daily_best", 0))
	daily_best_wave = int(parsed.get("daily_best_wave", 0))
	daily_cleared = str(parsed.get("daily_cleared", ""))
	daily_streak = int(parsed.get("daily_streak", 0))
	timed_best = int(parsed.get("timed_best", 0))
	timed_best_kills = int(parsed.get("timed_best_kills", 0))


# Never writes over the only good copy: if the game is closed at any moment,
# at least one complete save is left on disk.
func write() -> void:
	var data := {"gold": gold, "best": best, "best_wave": best_wave,
		"owned": owned, "equipped": equipped, "upgrades": upgrades, "sfx": sfx, "music": music,
		"sfx_volume": sfx_volume, "music_volume": music_volume, "shake_amount": shake_amount,
		"flashes": flashes, "score_numbers": score_numbers,
		"aim_sensitivity": aim_sensitivity, "aim_rotation": aim_rotation, "show_fps": show_fps,
		"lifetime_xp": lifetime_xp, "talents": talents, "stats": stats, "unlocked": unlocked,
		"discovered_perks": discovered_perks,
		"story_stars": story_stars, "daily_date": daily_date, "daily_best": daily_best,
		"daily_best_wave": daily_best_wave, "daily_cleared": daily_cleared,
		"daily_streak": daily_streak, "timed_best": timed_best,
		"timed_best_kills": timed_best_kills}
	var file := FileAccess.open(TEMP_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("Could not save: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(data))
	file.flush()
	var error := file.get_error()
	file.close()
	# Reads it back before trusting it.
	if error != OK or _load_file(TEMP_PATH).is_empty():
		push_warning("Could not save: the new file is incomplete")
		return
	# A damaged main file must never replace a good backup.
	if not _load_file(PATH).is_empty():
		DirAccess.rename_absolute(PATH, BACKUP_PATH)
	var _renamed := DirAccess.rename_absolute(TEMP_PATH, PATH)
	if _renamed != OK:
		push_warning("Could not save: %s" % error_string(_renamed))
