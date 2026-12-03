## One gold upgrade on the upgrades screen. Shows its icon, name, level and description, and a button to buy the next level.
extends Panel

## Emitted when the buy button is pressed. [param id] is the upgrade's key in [code]Data.UPGRADES[/code].
signal bought(id: String)

## Which upgrade this row shows; must match a key in [code]Data.UPGRADES[/code].
@export_enum("focus", "slow", "vitality", "regen", "recharge", "speed", "reach", "recover", "gold", "xp") var upgrade_id := "focus"


## Updates the row from [param save]: owned level, description (vitality shows progress to the next max health), and the button as MAX or the gold price (dimmed if too expensive).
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


## Emits [signal bought] with [member upgrade_id].
func _on_button_pressed() -> void:
	bought.emit(upgrade_id)
