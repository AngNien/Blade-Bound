extends Control

signal command(action: String, arg: String)


func refresh(game) -> void:
	$Version.text = "v%s" % ProjectSettings.get_setting("application/config/version", "")
	var rank: int = game.save.rank()
	var have: int = game.save.rank_progress()
	var need: int = game.save.rank_cost(rank)
	var points: int = game.save.points_free()
	$Rank.text = "RANK %d   •   %d / %d XP" % [rank, have, need]
	$RankBar.value = float(have) / need
	$TalentsButton.text = "TALENTS (%d)" % points if points > 0 else "TALENTS"
	$Gold.text = "GOLD  %d" % game.save.gold
	var blade: Dictionary = Data.BLADES[game.save.equipped]
	$Equipped.text = "Equipped: %s" % blade["name"]
	$Equipped.add_theme_color_override("font_color", blade["color"])
	$Best.text = "Best %d   •   Wave %d" % [game.save.best, game.save.best_wave]


func _on_play_pressed() -> void:
	command.emit("go", "modes")


func _on_armory_pressed() -> void:
	command.emit("go", "armory")


func _on_upgrades_pressed() -> void:
	command.emit("go", "upgrades")


func _on_leaderboard_pressed() -> void:
	command.emit("go", "leaderboard")


func _on_settings_pressed() -> void:
	command.emit("go", "settings")


func _on_talents_pressed() -> void:
	command.emit("go", "talents")


func _on_achievements_pressed() -> void:
	command.emit("go", "achievements")
