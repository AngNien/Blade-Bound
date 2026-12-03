## The achievements screen: a count of unlocked achievements above a list of rows.
extends Control

## Emitted when a button is pressed. [param action] is the command name and [param arg] its argument, both handled by the game.
signal command(action: String, arg: String)


## Shows how many achievements are unlocked and refreshes every row from [Save].
func refresh(_game) -> void:
	$Count.text = "%d / %d unlocked" % [Save.unlocked.size(), Data.ACHIEVEMENTS.size()]
	for row in $Scroll/Rows.get_children():
		row.refresh(Save)


## Returns to the More menu.
func _on_back_pressed() -> void:
	command.emit("go", "more")
