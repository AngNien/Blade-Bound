## One perk in the codex. Its effect stays hidden until you pick it in a run.
extends Panel

## Must match a key in Data.PERKS.
@export var perk_id := "shock"


## Shows the perk's real icon, name and description if [param save] has discovered it, otherwise a locked icon, the name dimmed and "Not discovered yet".
func refresh(save) -> void:
	var info: Dictionary = Data.PERKS[perk_id]
	var found: bool = save.discovered_perks.has(perk_id)
	$Title.text = info["name"]
	$Icon.texture = Data.icon("perk", perk_id) if found else load("res://Assets/icons/locked.svg")
	$Description.text = info["desc"] if found else "Not discovered yet"
	$Title.modulate = Color.WHITE if found else Color(1, 1, 1, 0.6)
	$Description.modulate = Color.WHITE if found else Color(1, 1, 1, 0.45)
