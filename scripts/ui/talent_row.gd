extends Panel

signal bought(id: String)

@export_enum("reroll", "headstart", "choice", "revive", "ward", "bounty", "wisdom", "chain") var talent_id := "reroll"


func refresh(save) -> void:
	var info: Dictionary = Data.TALENTS[talent_id]
	$Icon.texture = Data.icon("talent", talent_id)
	var owned: int = save.talent(talent_id)
	$Title.text = "%s   %d/%d" % [info["name"], owned, info["max"]]
	$Description.text = info["desc"]
	if owned >= info["max"]:
		$Button.text = "MAX"
		$Button.disabled = true
	else:
		$Button.text = "%d PT" % info["cost"]
		$Button.disabled = false
		$Button.modulate = Color.WHITE if save.points_free() >= info["cost"] else Color(0.55, 0.55, 0.6)


func _on_button_pressed() -> void:
	bought.emit(talent_id)
