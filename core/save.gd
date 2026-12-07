## The player's save: gold, upgrades, settings, stars and records. It is an autoload, so anything can use [code]Save.gold[/code] or [code]Save.write()[/code]. It loads itself at startup.
extends Node
## The main save file.
const PATH := "user://save.json"
## The save file of the first prototype, which only held the best score.
const OLD_PATH := "user://best.save"
## Where new data is written first, before it takes the place of the main file.
const TEMP_PATH := "user://save.json.tmp"
## Where the save before the latest one is kept.
const BACKUP_PATH := "user://save.backup.json"
## Where a main save that can't be read is set aside, instead of being deleted.
const DAMAGED_PATH := "user://save.damaged.json"

## What [method read] had to do: [code]""[/code], [code]"restored"[/code] or [code]"lost"[/code]. game.gd tells the player.
var recovery := ""
## The gold the player owns.
var gold := 0
## The best endless score.
var best := 0
## The best endless wave reached.
var best_wave := 0
## Id of the equipped blade.
var equipped := "aether"
## Ids of the blades the player owns.
var owned: Array = ["aether"]
## Levels of the permanent upgrades: upgrade id to level.
var upgrades := {}
## [code]true[/code] if sound effects are on.
var sfx := true
## [code]true[/code] if music is on.
var music := false
## The default value of each setting, by save key. Amounts are multipliers: 1.0 is 100%.
const SETTING_DEFAULTS := {"sfx": true, "music": false, "sfx_volume": 1.0, "music_volume": 1.0,
	"shake_amount": 1.0, "flashes": true, "score_numbers": true,
	"aim_sensitivity": 1.0, "aim_rotation": 1.0, "show_fps": false}
## Volume of sound effects from 0.0 to 1.0.
var sfx_volume := 1.0
## Volume of music from 0.0 to 1.0.
var music_volume := 1.0
## Strength of screen shake from 0.0 to 1.0.
var shake_amount := 1.0
## [code]true[/code] if screen flashes are on.
var flashes := true
## [code]true[/code] if floating score numbers are shown.
var score_numbers := true
## How short a drag can be and still reach full range, from 0.6 to 1.6. Higher is more sensitive.
var aim_sensitivity := 1.0
## How strongly turning the finger turns the aim, from 0.5 to 2.0.
var aim_rotation := 1.0
## [code]true[/code] if the frame rate is shown.
var show_fps := false
## All the XP from every run. It decides the rank.
var lifetime_xp := 0
## Levels of the talents: talent id to level.
var talents := {}
## Lifetime statistics and records that achievements use: stat id to value.
var stats := {}
## Ids of the achievements already unlocked.
var unlocked: Array = []
## Perks you have picked at least once. The codex reveals their effect.
var discovered_perks: Array = []
## Fusions you have made at least once. The codex reveals them.
var discovered_fusions: Array = []
## Id of the equipped skin, a key of [constant Data.SKINS].
var skin := "default"
## Ids of the skins the player owns.
var owned_skins: Array = ["default"]
## Ids of the curses picked for the next Endless run. See [constant Data.CURSES].
var curses: Array = []
## Story: level id to star bits. See modes/story.gd.
var story_stars := {}
## The date of the daily run that [member daily_best] belongs to.
var daily_date := ""
## The best score in the daily run.
var daily_best := 0
## The best wave in the daily run.
var daily_best_wave := 0
## The date of the last daily run that was cleared.
var daily_cleared := ""
## How many days in a row the daily run was cleared. See [method streak_for].
var daily_streak := 0
## The best score in the timed mode.
var timed_best := 0
## The best kill count in the timed mode.
var timed_best_kills := 0


## Returns the star bits earned on the story level [param id], or 0 if none.
func story_mask(id: String) -> int:
	return int(story_stars.get(id, 0))


## Returns the streak that is still alive on [param day]: [member daily_streak] if the daily run was cleared that day or the day before, otherwise 0.
func streak_for(day: String) -> int:
	var yesterday := Time.get_date_string_from_unix_time(
		Time.get_unix_time_from_datetime_string(day) - 86400)
	if daily_cleared == day or daily_cleared == yesterday:
		return daily_streak
	return 0


## Returns the level owned of the permanent upgrade [param id].
func level_of(id: String) -> int:
	return int(upgrades.get(id, 0))


## Returns the gold price of the next level of the upgrade [param id].
func price_of(id: String) -> int:
	var info: Dictionary = Data.UPGRADES[id]
	return int(info["base"]) + int(info["step"]) * level_of(id)


## Buys one level of the upgrade [param id] and saves. Returns [code]false[/code] if it is at its maximum or the player can't afford it.
func buy_upgrade(id: String) -> bool:
	if level_of(id) >= int(Data.UPGRADES[id]["max"]) or gold < price_of(id):
		return false
	gold -= price_of(id)
	upgrades[id] = level_of(id) + 1
	write()
	return true


# ---- XP ranks: all XP from every run counts. Each rank gives 1 talent point.

## Returns the XP needed to go from rank [param index] to the next one.
func rank_cost(index: int) -> int:
	return 60 + 30 * index


## Returns the player's XP rank, worked out from [member lifetime_xp]. All XP from every run counts. Each rank gives 1 talent point.
func rank() -> int:
	var left := lifetime_xp
	var result := 0
	while left >= rank_cost(result):
		left -= rank_cost(result)
		result += 1
	return result


## Returns the XP collected toward the next rank.
func rank_progress() -> int:
	var left := lifetime_xp
	var result := 0
	while left >= rank_cost(result):
		left -= rank_cost(result)
		result += 1
	return left


## Returns the level owned of the talent [param id].
func talent(id: String) -> int:
	return int(talents.get(id, 0))


## Returns the talent points not spent yet: the rank minus the cost of all talents bought.
func points_free() -> int:
	var spent := 0
	for id in Data.TALENT_ORDER:
		spent += talent(id) * int(Data.TALENTS[id]["cost"])
	return rank() - spent


## Buys one level of the talent [param id] and saves. Returns [code]false[/code] if it is at its maximum or there are not enough points.
func buy_talent(id: String) -> bool:
	var info: Dictionary = Data.TALENTS[id]
	if talent(id) >= int(info["max"]) or points_free() < int(info["cost"]):
		return false
	talents[id] = talent(id) + 1
	write()
	return true


# ---- achievements

## Returns the value of the stat [param id], or 0 if it has no value yet.
func stat(id: String) -> int:
	return int(stats.get(id, 0))


## Adds [param amount] to the stat [param id].
func stat_add(id: String, amount: int) -> void:
	stats[id] = stat(id) + amount


## Sets the stat [param id] to [param value] if that is higher than what it is now.
func stat_max(id: String, value: int) -> void:
	stats[id] = maxi(stat(id), value)


## Unlocks every achievement whose goal is met, pays the gold, saves and returns the newly unlocked ones as entries of [constant Data.ACHIEVEMENTS].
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


## Buys the blade [param id] if it is not owned, then equips it and saves. Returns [code]false[/code] if the gold or rank is not enough.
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


## Returns [code]true[/code] if the skin [param id] can be bought: its achievement, if it needs one, is unlocked.
func skin_available(id: String) -> bool:
	var needed: String = Data.SKINS[id].get("achievement", "")
	return needed == "" or unlocked.has(needed)


## Buys the skin [param id] if it is not owned, then equips it and saves. Returns [code]false[/code] if it is locked or the gold is not enough.
func choose_skin(id: String) -> bool:
	if not Data.SKINS.has(id):
		return false
	if not owned_skins.has(id):
		var cost: int = Data.SKINS[id]["cost"]
		if gold < cost or not skin_available(id):
			return false
		gold -= cost
		owned_skins.append(id)
	skin = id
	write()
	return true


## Turns the Endless curse [param id] on or off and saves.
func toggle_curse(id: String) -> void:
	if curses.has(id):
		curses.erase(id)
	elif Data.CURSES.has(id):
		curses.append(id)
	write()


## Returns the total heat of the curses picked for Endless.
func heat() -> int:
	var total := 0
	for id in curses:
		total += int(Data.CURSES[id]["heat"])
	return total


## Returns the contents of the save file at [param path], or an empty [Dictionary] if it can't be used.
func _load_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		return {}
	if typeof(json.data) != TYPE_DICTIONARY or not json.data.has("gold"):
		return {}
	return json.data


## Finds the newest usable copy of the save (main file, temp file, then backup) and puts it back in place if needed. Sets [member recovery].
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


## Reads the save at startup and pays any achievements it has already earned.
func _ready() -> void:
	read()
	# Pays any achievements your existing save already earned.
	collect_achievements()


## Loads the save into the variables, using a default for anything missing and limiting the settings to their range. Keeps the best score from the first prototype if there is no other save.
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
	# Saves from 1.5 called fusions synergies.
	discovered_fusions = parsed.get("discovered_fusions", parsed.get("discovered_synergies", []))
	if stats.has("synergies_found") and not stats.has("fusions_found"):
		stats["fusions_found"] = stats["synergies_found"]
	stats.erase("synergies_found")
	owned_skins = parsed.get("owned_skins", ["default"])
	if not owned_skins.has("default"):
		owned_skins.append("default")
	skin = str(parsed.get("skin", "default"))
	if not Data.SKINS.has(skin) or not owned_skins.has(skin):
		skin = "default"
	curses = (parsed.get("curses", []) as Array).filter(func(id): return Data.CURSES.has(id))
	story_stars = parsed.get("story_stars", {})
	daily_date = str(parsed.get("daily_date", ""))
	daily_best = int(parsed.get("daily_best", 0))
	daily_best_wave = int(parsed.get("daily_best_wave", 0))
	daily_cleared = str(parsed.get("daily_cleared", ""))
	daily_streak = int(parsed.get("daily_streak", 0))
	timed_best = int(parsed.get("timed_best", 0))
	timed_best_kills = int(parsed.get("timed_best_kills", 0))


## Saves everything to disk. Never writes over the only good copy: if the game is closed at any moment, at least one complete save is left on disk.
func write() -> void:
	var data := {"gold": gold, "best": best, "best_wave": best_wave,
		"owned": owned, "equipped": equipped, "upgrades": upgrades, "sfx": sfx, "music": music,
		"sfx_volume": sfx_volume, "music_volume": music_volume, "shake_amount": shake_amount,
		"flashes": flashes, "score_numbers": score_numbers,
		"aim_sensitivity": aim_sensitivity, "aim_rotation": aim_rotation, "show_fps": show_fps,
		"lifetime_xp": lifetime_xp, "talents": talents, "stats": stats, "unlocked": unlocked,
		"discovered_perks": discovered_perks, "discovered_fusions": discovered_fusions,
		"skin": skin, "owned_skins": owned_skins, "curses": curses,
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
