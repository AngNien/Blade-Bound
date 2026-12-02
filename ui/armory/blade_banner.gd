# Shows the blade a run will be played with, in its own colour.
extends Panel


func show_blade(caption: String, id: String) -> void:
	var info: Dictionary = Data.BLADES[id]
	var color: Color = info["color"]
	$Caption.text = caption
	$Name.text = info["name"]
	$Name.add_theme_color_override("font_color", color)
	$Description.text = info["desc"]
	$Icon.texture = Data.icon("blade", id)
	$Frame.modulate = Color(color, 0.8)
