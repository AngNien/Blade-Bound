## The pause menu shown during a run, with resume, perks and fusions, settings and end run.
extends Control

## Emitted when a button is pressed. [param action] is the command name and [param arg] its argument, both handled by the game.
signal command(action: String, arg: String)


## Shows how many fusions are ready on the PERKS & FUSIONS button. The game argument is unused.
func refresh(_game) -> void:
	var ready: int = Run.open_fusions().size()
	$FusionsButton.text = "PERK LAB" if Run.lab else "PERKS & FUSIONS" + ("  (%d)" % ready if ready > 0 else "")


## Opens the fusion screen, which also lists your perks.
func _on_fusions_pressed() -> void:
	command.emit("go", "labopen" if Run.lab else "fuse")


## Resumes the run.
func _on_resume_pressed() -> void:
	command.emit("resume", "")


## Opens the settings.
func _on_settings_pressed() -> void:
	command.emit("go", "settings")


## Ends the current run.
func _on_end_run_pressed() -> void:
	command.emit("quit_run", "")
