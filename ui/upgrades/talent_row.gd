## One talent on the talents screen. Shows its icon, name, level and description, and a button to buy the next level with talent points.
extends Panel

## Emitted when the buy button is pressed. [param id] is the talent's key in [code]Data.TALENTS[/code].
signal bought(id: String)

## Which talent this row shows; must match a key in [code]Data.TALENTS[/code].
@export_enum("reroll", "headstart", "choice", "revive", "ward", "bounty", "wisdom", "chain") var talent_id := "reroll"


## Updates the row from [param save]: owned level, and the button as MAX, or the point cost (dimmed if not enough free points).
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


## Emits [signal bought] with [member talent_id].
func _on_button_pressed() -> void:
	bought.emit(talent_id)
