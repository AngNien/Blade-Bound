## One skin in the skin shop: a colour swatch, its name and description, and a buy or equip button. Skins only change how you look.
extends Panel

## Emitted when the card's button is pressed. [param id] is this card's [member skin_id].
signal chosen(id: String)

## The skin this card shows; a key of [code]Data.SKINS[/code].
@export var skin_id := "default"


## Updates the card from [param save]. The button reads EQUIPPED, EQUIP, BUY with the price, FREE, or LOCKED when its achievement is missing, and is dimmed when the skin can't be used or afforded.
func refresh(save) -> void:
	var info: Dictionary = Data.SKINS[skin_id]
	var color: Color = info["color"]
	if skin_id == "default":
		color = Data.BLADES[save.equipped]["color"]
	$Title.text = info["name"]
	$Description.text = info["desc"]
	$Swatch.color = color
	$Swatch/Inner.color = color.darkened(0.55)
	$Title.add_theme_color_override("font_color", color.lightened(0.15))
	var owned: bool = save.owned_skins.has(skin_id)
	var open: bool = save.skin_available(skin_id)
	var label := "BUY  %d" % info["cost"] if info["cost"] > 0 else "UNLOCK"
	if save.skin == skin_id:
		label = "EQUIPPED"
	elif owned:
		label = "EQUIP"
	elif not open:
		label = "LOCKED"
	$Button.text = label
	var usable: bool = owned or (open and save.gold >= int(info["cost"]))
	$Button.modulate = Color.WHITE if usable else Color(0.55, 0.55, 0.6)


## Cycles the Prismatic swatch through every colour.
func _process(_delta: float) -> void:
	if visible and Data.SKINS[skin_id].get("rainbow", false):
		var color := Color.from_hsv(fmod(Time.get_ticks_msec() / 1000.0 * 0.35, 1.0), 0.7, 1.0)
		$Swatch.color = color
		$Swatch/Inner.color = color.darkened(0.55)
		$Title.add_theme_color_override("font_color", color.lightened(0.15))


## Emits [signal chosen] with this card's skin.
func _on_button_pressed() -> void:
	chosen.emit(skin_id)
