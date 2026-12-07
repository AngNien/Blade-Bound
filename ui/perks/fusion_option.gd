## One fusion on the fusion screen: its icon, name, the two perks it joins and what it does. Emits [signal picked] when pressed.
extends Button

## Emitted when the option is pressed. [param id] is the fusion's key in [member Data.fusions].
signal picked(id: String)

## Key of the fusion shown, set by [method refresh].
var fusion_id := ""


## Shows the fusion [param id].
func refresh(id: String) -> void:
	fusion_id = id
	var info: Dictionary = Data.fusions[id]
	var pair: Array = info["perks"]
	$Icon.texture = Data.fusion_icon(id)
	$Title.text = info["name"]
	$Pair.text = "%s  +  %s" % [Data.perks[pair[0]]["name"], Data.perks[pair[1]]["name"]]
	$Description.text = info["desc"]


## Connected to the button's press; emits [signal picked] with [member fusion_id].
func _on_pressed() -> void:
	picked.emit(fusion_id)
