extends RefCounted

const Data = preload("res://scripts/data.gd")
const PATH := "user://save.json"
const OLD_PATH := "user://best.save"

var gold := 0
var best := 0
var best_wave := 0
var equipped := "aether"
var owned: Array = ["aether"]
var upgrades := {}
var sfx := true
var music := false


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


# Buys the blade if needed, then equips it.
func choose_blade(id: String) -> bool:
	if not owned.has(id):
		var cost: int = Data.BLADES[id]["cost"]
		if gold < cost:
			return false
		gold -= cost
		owned.append(id)
	equipped = id
	write()
	return true


func read() -> void:
	if not FileAccess.file_exists(PATH):
		# Keep the best score from the first prototype.
		if FileAccess.file_exists(OLD_PATH):
			var old := FileAccess.open(OLD_PATH, FileAccess.READ)
			if old:
				best = old.get_32()
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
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


func write() -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"gold": gold, "best": best, "best_wave": best_wave,
			"owned": owned, "equipped": equipped, "upgrades": upgrades, "sfx": sfx, "music": music}))
