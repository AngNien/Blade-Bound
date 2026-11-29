extends Panel

signal chosen(id: String)

const Data = preload("res://scripts/data.gd")

@export_enum("aether", "viper", "phantom", "sunburst", "executioner", "storm", "frost", "gravity", "twin", "reaper", "detonator") var blade_id := "aether"


func refresh(save) -> void:
	var info: Dictionary = Data.BLADES[blade_id]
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


func _on_button_pressed() -> void:
	chosen.emit(blade_id)
