## One fusion in the codex. It shows the two perks that make it, and stays hidden until you fuse them in a run.
extends Panel

## Must match a key in [member Data.fusions]. Set before the entry is added.
@export var synergy_id := "thunder_echo"


## Shows the synergy's icon, name and effect if [param save] has found it; otherwise ??? and only the two perks it needs.
func refresh(save) -> void:
	var info: Dictionary = Data.fusions[synergy_id]
	var found: bool = save.discovered_fusions.has(synergy_id)
	var pair: Array = info["perks"].map(func(id): return Data.perks[id]["name"])
	$Title.text = info["name"] if found else "???"
	$Pair.text = "%s  +  %s  (level %d)" % [pair[0], pair[1], Data.FUSE_LEVEL]
	$Icon.texture = Data.fusion_icon(synergy_id) if found else load("res://Assets/icons/locked.svg")
	$Description.text = info["desc"] if found else "Take both perks to level 4, then fuse them"
	$Title.modulate = Color.WHITE if found else Color(1, 1, 1, 0.6)
	$Description.modulate = Color.WHITE if found else Color(1, 1, 1, 0.45)
