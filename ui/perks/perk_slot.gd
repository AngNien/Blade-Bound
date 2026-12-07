## One of the perk slots on the fusion screen: the icon of a held perk and its level, or an empty frame.
extends Panel


## Shows the perk [param id], or an empty slot if [param id] is empty. The level is the taken level, and the fusion bonus is shown after it.
func refresh(id: String) -> void:
	var empty := id == ""
	$Icon.visible = not empty
	$Badge.visible = not empty
	$Level.text = "EMPTY" if empty else _level_text(id)
	$Level.modulate.a = 0.4 if empty else 1.0
	if empty:
		return
	$Icon.texture = Data.perk_icon(id)
	$Badge.texture = Data.trigger_icon(id)
	$Level.add_theme_color_override("font_color", Palette.GOLD if Run.taken(id) >= Data.FUSE_LEVEL else Color.WHITE)


## Returns the level text of the held perk [param id], like [code]4/10 +4[/code].
func _level_text(id: String) -> String:
	var bonus: int = Run.perk(id) - Run.taken(id)
	return "%d/%d" % [Run.taken(id), Data.MAX_PERK] + (" +%d" % bonus if bonus > 0 else "")
