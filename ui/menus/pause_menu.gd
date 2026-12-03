## The pause menu shown during a run, with resume, settings and end run.
extends Control

## Emitted when a button is pressed. [param action] is the command name and [param arg] its argument, both handled by the game.
signal command(action: String, arg: String)


## Does nothing; the menu is static.
func refresh(_game) -> void:
	pass


## Resumes the run.
func _on_resume_pressed() -> void:
	command.emit("resume", "")


## Opens the settings.
func _on_settings_pressed() -> void:
	command.emit("go", "settings")


## Ends the current run.
func _on_end_run_pressed() -> void:
	command.emit("quit_run", "")
