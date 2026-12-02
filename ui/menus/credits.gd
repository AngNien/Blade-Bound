# Edit the text in ui/menus/credits.tscn to add names.
extends Control

signal command(action: String, arg: String)


func refresh(_game) -> void:
	pass


func _on_back_pressed() -> void:
	command.emit("go", "more")
