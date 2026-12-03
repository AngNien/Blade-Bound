## Shows the blade a run will be played with, in its own colour.
extends Panel


## Shows the blade [param id] from [code]Data.BLADES[/code] under the heading [param caption], with its name, description, icon and colour.
func show_blade(caption: String, id: String) -> void:
	var info: Dictionary = Data.BLADES[id]
	var color: Color = info["color"]
	$Caption.text = caption
	$Name.text = info["name"]
	$Name.add_theme_color_override("font_color", color)
	$Description.text = info["desc"]
	$Icon.texture = Data.icon("blade", id)
	$Frame.modulate = Color(color, 0.8)
