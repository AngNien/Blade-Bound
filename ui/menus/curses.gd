## The curse screen for Endless. Each curse makes the run harder and adds heat; heat raises the final score and the gold you earn. The picks are saved for the next runs.
extends Control

## Emitted when a button is pressed. [param action] is the command name and [param arg] its argument, both handled by the game.
signal command(action: String, arg: String)


## Connects every row's [signal toggled_curse] signal.
func _ready() -> void:
	for row in $Scroll/Rows.get_children():
		row.toggled_curse.connect(_on_toggled)


## Shows the total heat and its rewards, and refreshes every row from [Save].
func refresh(_game) -> void:
	var heat: int = Save.heat()
	$Heat.text = "HEAT  %d" % heat
	$Reward.text = "+%d%% final score   •   +%d%% gold" % [roundi(heat * Data.CURSE_SCORE * 100.0), roundi(heat * Data.CURSE_GOLD * 100.0)]
	for row in $Scroll/Rows.get_children():
		row.refresh(Save)


## Asks the game to turn the curse [param id] on or off.
func _on_toggled(id: String) -> void:
	command.emit("curse", id)


## Turns every curse off.
func _on_clear_pressed() -> void:
	command.emit("curse", "")


## Returns to the Endless page.
func _on_back_pressed() -> void:
	command.emit("go", "brief")
