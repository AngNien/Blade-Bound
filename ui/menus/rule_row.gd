## One line of information on the screen shown before a run: a coloured accent, a heading and a detail text.
extends Panel


## Shows the row with [param heading] and [param detail]; [param color] tints the accent bar and the heading.
func show_rule(heading: String, detail: String, color: Color) -> void:
	$Accent.color = color
	$Heading.text = heading
	$Heading.add_theme_color_override("font_color", color)
	$Detail.text = detail
	show()
