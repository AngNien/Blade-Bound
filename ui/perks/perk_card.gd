## One perk choice card on the perk screen. Shows the perk's icon, name, description and the level it would reach, and emits [signal picked] when pressed.
extends Button

## Emitted when the card is pressed. [param id] is the perk's key in [code]Data.PERKS[/code].
signal picked(id: String)

## Key of the perk currently shown, set by [method refresh].
var perk_id := ""


## Shows the perk [param id]. [param rank] is the perk's current level, so the card displays the next level, [code]rank + 1[/code], out of [code]Data.MAX_PERK[/code].
func refresh(id: String, rank: int) -> void:
	perk_id = id
	$Icon.texture = Data.icon("perk", id)
	$Title.text = Data.PERKS[id]["name"]
	$Description.text = Data.PERKS[id]["desc"]
	$Rank.text = "Level %d / %d" % [rank + 1, Data.MAX_PERK]
	$Progress.value = rank + 1


## Connected to the button's press; emits [signal picked] with [member perk_id].
func _on_pressed() -> void:
	picked.emit(perk_id)
