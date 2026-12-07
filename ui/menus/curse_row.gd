## One curse on the curse screen: its name, heat and what it does. Pressing it turns the curse on or off.
extends Button

## Emitted when the row is pressed. [param id] is this row's [member curse_id].
signal toggled_curse(id: String)

## Must match a key in [constant Data.CURSES].
@export var curse_id := "swarm"


## Shows the curse from [constant Data.CURSES], lit up if [param save] has it picked.
func refresh(save) -> void:
	var info: Dictionary = Data.CURSES[curse_id]
	var on: bool = save.curses.has(curse_id)
	$Title.text = info["name"]
	$Description.text = info["desc"]
	$Heat.text = "+%d HEAT" % info["heat"]
	$State.text = "ON" if on else "OFF"
	$State.add_theme_color_override("font_color", Palette.ORANGE if on else Color(1, 1, 1, 0.4))
	self_modulate = Color(1.6, 1.0, 0.6) if on else Color.WHITE
	$Title.modulate = Color.WHITE if on else Color(1, 1, 1, 0.75)


## Emits [signal toggled_curse] with this row's curse.
func _on_pressed() -> void:
	toggled_curse.emit(curse_id)
