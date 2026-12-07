## One perk choice card on the perk screen. Shows the perk's icon, name, family, description, the level it would reach and the perks it pairs with for a synergy, and emits [signal picked] when pressed.
extends Button

## Emitted when the card is pressed. [param id] is the perk's key in [code]Data.PERKS[/code].
signal picked(id: String)

## Key of the perk currently shown, set by [method refresh].
var perk_id := ""


## Shows the perk [param id]. [param rank] is the perk's current level, so the card displays the next level, [code]rank + 1[/code], out of [code]Data.MAX_PERK[/code].
func refresh(id: String, rank: int) -> void:
	perk_id = id
	$Icon.texture = Data.icon("perk", id)
	$Title.text = Data.PERKS[id]["name"]
	$Description.text = Data.PERKS[id]["desc"]
	$Rank.text = "Level %d / %d" % [rank + 1, Data.MAX_PERK]
	$Progress.value = rank + 1
	$Tag.text = Data.PERKS[id]["tag"]
	_show_synergy(id, rank + 1)


## Shows which perks [param id] pairs with for a synergy. If reaching [param next_level] wakes one up, that is shown in gold instead. A synergy you haven't found yet shows as ??? until then.
func _show_synergy(id: String, next_level: int) -> void:
	var partners: Array = []
	for syn in Data.synergies_of(id):
		if Run.synergy(syn):
			continue
		var partner: String = Data.partner_of(syn, id)
		if next_level >= Data.SYNERGY_LEVEL and Run.perk(partner) >= Data.SYNERGY_LEVEL:
			$Synergy.text = "WAKES  %s!" % Data.SYNERGIES[syn]["name"]
			$Synergy.add_theme_color_override("font_color", Palette.GOLD)
			return
		partners.append(Data.PERKS[partner]["name"])
	$Synergy.add_theme_color_override("font_color", Palette.VIOLET)
	$Synergy.text = "PAIRS: %s" % ", ".join(partners) if not partners.is_empty() else ""


## Connected to the button's press; emits [signal picked] with [member perk_id].
func _on_pressed() -> void:
	picked.emit(perk_id)
