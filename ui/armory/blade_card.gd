## One blade in the armory, with its icon, name, description and a buy or equip button.
extends Panel

## Emitted when the card's button is pressed. [param id] is this card's [member blade_id].
signal chosen(id: String)

## The blade this card shows; a key of [code]Data.BLADES[/code].
@export_enum("aether", "viper", "phantom", "sunburst", "executioner", "storm", "frost", "gravity", "twin", "reaper", "detonator") var blade_id := "aether"


## Updates the card from [param save]. The button reads EQUIPPED, EQUIP, BUY with the price, or the rank needed when locked, and is dimmed when the blade can't be used or afforded.
func refresh(save) -> void:
	var info: Dictionary = Data.BLADES[blade_id]
	$Icon.texture = Data.icon("blade", blade_id)
	$Title.text = info["name"]
	$Title.add_theme_color_override("font_color", info["color"])
	$Description.text = info["desc"]
	var label := "BUY  %d" % info["cost"]
	if save.equipped == blade_id:
		label = "EQUIPPED"
	elif save.owned.has(blade_id):
		label = "EQUIP"
	var needed: int = info.get("rank", 0)
	var locked: bool = not save.owned.has(blade_id) and save.rank() < needed
	if locked:
		label = "RANK %d  •  %d" % [needed, info["cost"]]
	$Button.text = label
	var usable: bool = save.owned.has(blade_id) or (save.gold >= info["cost"] and not locked)
	$Button.modulate = Color.WHITE if usable else Color(0.55, 0.55, 0.6)


## Emits [signal chosen] with this card's blade.
func _on_button_pressed() -> void:
	chosen.emit(blade_id)
