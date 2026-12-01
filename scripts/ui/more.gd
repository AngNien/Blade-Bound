extends Control

signal command(action: String, arg: String)


func refresh(_game) -> void:
	pass


func _on_perks_pressed() -> void:
	command.emit("go", "perks")


func _on_achievements_pressed() -> void:
	command.emit("go", "achievements")


func _on_settings_pressed() -> void:
	command.emit("go", "settings")


func _on_credits_pressed() -> void:
	command.emit("go", "credits")


func _on_back_pressed() -> void:
	command.emit("go", "title")
