## One perk choice card on the perk screen. Shows the perk's icon (with its trigger badge for generated perks), name, family, description at the level it would reach, its level, and the perks it can fuse with. Emits [signal picked] when pressed.
extends Button

## Emitted when the card is pressed. [param id] is the perk's key in [member Data.perks].
signal picked(id: String)

## The most fusion partners named on the card before the rest are counted.
const MAX_NAMES := 2

## Key of the perk currently shown, set by [method refresh].
var perk_id := ""


## Shows the perk [param id]. [param rank] is the perk's levels taken since its last fusion, so the card shows the next one, [code]rank + 1[/code], out of [constant Data.MAX_PERK]. Levels from fusions are shown as a bonus.
func refresh(id: String, rank: int) -> void:
	perk_id = id
	var info: Dictionary = Data.perks[id]
	$Icon.texture = Data.perk_icon(id)
	$TriggerBadge.texture = Data.trigger_icon(id)
	$Title.text = info["name"]
	var bonus: int = Run.perk(id) - rank
	$Description.text = Data.perk_text(id, mini(Data.MAX_PERK, rank + 1 + bonus))
	$Rank.text = "Level %d / %d" % [rank + 1, Data.MAX_PERK] + ("  +%d" % bonus if bonus > 0 else "")
	$Progress.value = rank + 1
	$Tag.text = info["tag"]
	_show_fusions(id, rank + 1)


## Shows which perks [param id] can fuse with. If reaching [param next_level] makes a fusion possible, that is shown in gold instead.
func _show_fusions(id: String, next_level: int) -> void:
	var partners: Array = []
	for fusion_id in Data.fusions_of(id):
		if Run.fused(fusion_id):
			continue
		var partner: String = Data.partner_of(fusion_id, id)
		if next_level >= Data.FUSE_LEVEL and Run.taken(partner) >= Data.FUSE_LEVEL:
			$Fusion.text = "CAN FUSE: %s!" % Data.fusions[fusion_id]["name"]
			$Fusion.add_theme_color_override("font_color", Palette.GOLD)
			return
		# Partners you hold come first.
		if Run.taken(partner) > 0:
			partners.push_front(Data.perks[partner]["name"])
		else:
			partners.append(Data.perks[partner]["name"])
	$Fusion.add_theme_color_override("font_color", Palette.VIOLET)
	if partners.is_empty():
		$Fusion.text = ""
		return
	var names := ", ".join(partners.slice(0, MAX_NAMES))
	if partners.size() > MAX_NAMES:
		names += " +%d" % (partners.size() - MAX_NAMES)
	$Fusion.text = "FUSES: %s" % names


## Connected to the button's press; emits [signal picked] with [member perk_id].
func _on_pressed() -> void:
	picked.emit(perk_id)
