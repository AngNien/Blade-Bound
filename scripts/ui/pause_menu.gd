extends Control

signal command(action: String, arg: String)


func refresh(_game) -> void:
	pass


func _on_resume_pressed() -> void:
	command.emit("resume", "")


func _on_settings_pressed() -> void:
	command.emit("go", "settings")


func _on_end_run_pressed() -> void:
	command.emit("quit_run", "")
