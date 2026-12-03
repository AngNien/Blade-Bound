## The gold upgrades screen, where gold is spent on permanent upgrades. Has a tab to the talents screen.
extends Control

## Emitted to ask the game to run [param action] with [param arg], e.g. [code]"go"[/code] with a screen name.
signal command(action: String, arg: String)


## Connects every row's [signal bought] signal to [method _on_bought].
func _ready() -> void:
	for row in $Rows.get_children():
		row.bought.connect(_on_bought)


## Shows the gold, refreshes every row from [code]Save[/code] and shows the free talent points on the talents tab. The game argument is unused.
func refresh(_game) -> void:
	$Gold.text = "GOLD  %d" % Save.gold
	for row in $Rows.get_children():
		row.refresh(Save)
	var points: int = Save.points_free()
	$TalentsTab.text = "TALENTS (%d)" % points if points > 0 else "TALENTS"


## Emits [signal command] with [code]"buy"[/code] and the upgrade [param id].
func _on_bought(id: String) -> void:
	command.emit("buy", id)


## Emits [signal command] to go to the [code]"talents"[/code] screen.
func _on_tab_pressed() -> void:
	command.emit("go", "talents")


## Emits [signal command] to go to the [code]"title"[/code] screen.
func _on_back_pressed() -> void:
	command.emit("go", "title")
