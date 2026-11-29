extends Control

signal command(action: String, arg: String)

const Data = preload("res://scripts/data.gd")


func refresh(game) -> void:
	$Gold.text = "GOLD  %d" % game.save.gold
	var blade: Dictionary = Data.BLADES[game.save.equipped]
	$Equipped.text = "Equipped: %s" % blade["name"]
	$Equipped.add_theme_color_override("font_color", blade["color"])
	$Best.text = "Best %d   •   Wave %d" % [game.save.best, game.save.best_wave]


func _on_play_pressed() -> void:
	command.emit("play", "")


func _on_armory_pressed() -> void:
	command.emit("go", "armory")


func _on_upgrades_pressed() -> void:
	command.emit("go", "upgrades")


func _on_settings_pressed() -> void:
	command.emit("go", "settings")
