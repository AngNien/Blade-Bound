## One row of the Perk Lab: a name, a description, a value, and a minus and a plus button. The lab uses it for perks (level), fusions (made or not) and weapons (equipped or not).
extends Panel

## Emitted when a button is pressed. [param delta] is [code]-1[/code] for the minus button and [code]1[/code] for the plus button.
signal changed(id: String, delta: int)

## Key of the perk, fusion or weapon this row shows.
var item_id := ""


## Fills the row. [param color] tints the name, [param active] lights the row up (a held perk, a made fusion, the equipped weapon), [param minus] and [param plus] are the button labels, and an empty one hides that button.
func setup(id: String, title: String, desc: String, value: String, color: Color, active: bool, minus: String, plus: String) -> void:
	item_id = id
	$Title.text = title
	$Title.add_theme_color_override("font_color", color)
	$Description.text = desc
	$Value.text = value
	$Value.modulate = Color(1, 0.85, 0.3) if active else Color(1, 1, 1, 0.55)
	$Minus.visible = minus != ""
	$Minus.text = minus
	$Plus.visible = plus != ""
	$Plus.text = plus
	modulate = Color.WHITE if active else Color(1, 1, 1, 0.8)


## Emits [signal changed] with [code]-1[/code].
func _on_minus_pressed() -> void:
	changed.emit(item_id, -1)


## Emits [signal changed] with [code]1[/code].
func _on_plus_pressed() -> void:
	changed.emit(item_id, 1)
