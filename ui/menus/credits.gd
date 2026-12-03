## The credits screen. Edit the text in [code]ui/menus/credits.tscn[/code] to add names.
extends Control

## Emitted when a button is pressed. [param action] is the command name and [param arg] its argument, both handled by the game.
signal command(action: String, arg: String)


## Does nothing; the credits text is static.
func refresh(_game) -> void:
	pass


## Returns to the More menu.
func _on_back_pressed() -> void:
	command.emit("go", "more")
