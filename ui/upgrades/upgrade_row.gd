extends Panel

signal bought(id: String)

@export_enum("focus", "slow", "vitality", "regen", "recharge", "speed", "reach", "recover", "gold", "xp") var upgrade_id := "focus"


func refresh(save) -> void:
	var info: Dictionary = Data.UPGRADES[upgrade_id]
	$Icon.texture = Data.icon("upgrade", upgrade_id)
	var owned: int = save.level_of(upgrade_id)
	var maxed: bool = owned >= info["max"]
	$Title.text = "%s   %d/%d" % [info["name"], owned, info["max"]]
	var detail: String = info["desc"]
	if upgrade_id == "vitality":
		detail = "+3 max health" if maxed else "%d more for +1 max health" % (5 - owned % 5)
	$Description.text = detail
	if maxed:
		$Button.text = "MAX"
		$Button.disabled = true
	else:
		var price: int = save.price_of(upgrade_id)
		$Button.text = str(price)
		$Button.disabled = false
		$Button.modulate = Color.WHITE if save.gold >= price else Color(0.55, 0.55, 0.6)


func _on_button_pressed() -> void:
	bought.emit(upgrade_id)
