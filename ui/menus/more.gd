## The More menu, with links to the perk codex, achievements, settings and credits.
extends Control

## Emitted when a button is pressed. [param action] is the command name and [param arg] its argument, both handled by the game.
signal command(action: String, arg: String)


## Does nothing; the menu is static.
func refresh(_game) -> void:
	pass


## Opens the perk codex.
func _on_perks_pressed() -> void:
	command.emit("go", "perks")


## Opens the achievements screen.
func _on_achievements_pressed() -> void:
	command.emit("go", "achievements")


## Opens the settings.
func _on_settings_pressed() -> void:
	command.emit("go", "settings")


## Starts a Perk Lab run.
func _on_lab_pressed() -> void:
	command.emit("go", "lab")


## Opens the credits.
func _on_credits_pressed() -> void:
	command.emit("go", "credits")


## Returns to the title screen.
func _on_back_pressed() -> void:
	command.emit("go", "title")
