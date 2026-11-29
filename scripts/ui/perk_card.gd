extends Button

signal picked(id: String)

const Data = preload("res://scripts/data.gd")

var perk_id := ""


func refresh(id: String, rank: int) -> void:
	perk_id = id
	$Title.text = Data.PERKS[id]["name"]
	$Description.text = Data.PERKS[id]["desc"]
	$Rank.text = "Level %d / %d" % [rank + 1, Data.MAX_PERK]
	$Progress.value = rank + 1


func _on_pressed() -> void:
	picked.emit(perk_id)
