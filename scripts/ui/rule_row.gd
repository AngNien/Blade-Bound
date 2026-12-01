# One line of information on the screen shown before a run.
extends Panel


func show_rule(heading: String, detail: String, color: Color) -> void:
	$Accent.color = color
	$Heading.text = heading
	$Heading.add_theme_color_override("font_color", color)
	$Detail.text = detail
	show()
