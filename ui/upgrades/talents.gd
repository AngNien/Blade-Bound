## The talents screen, where talent points are spent. Has a tab to switch to the gold upgrades.
extends Control

## Emitted to ask the game to run [param action] with [param arg], e.g. [code]"go"[/code] with a screen name.
signal command(action: String, arg: String)


## Connects every row's [signal bought] signal to [method _on_bought].
func _ready() -> void:
	for row in $Rows.get_children():
		row.bought.connect(_on_bought)


## Shows the free talent points and refreshes every row from [code]Save[/code]. The game argument is unused.
func refresh(_game) -> void:
	$Points.text = "TALENT POINTS  %d" % Save.points_free()
	for row in $Rows.get_children():
		row.refresh(Save)


## Emits [signal command] with [code]"talent"[/code] and the talent [param id].
func _on_bought(id: String) -> void:
	command.emit("talent", id)


## Emits [signal command] to go to the [code]"upgrades"[/code] screen.
func _on_tab_pressed() -> void:
	command.emit("go", "upgrades")


## Emits [signal command] to go to the [code]"title"[/code] screen.
func _on_back_pressed() -> void:
	command.emit("go", "title")
