## The armory screen, listing every blade and weapon as a card that can be bought or equipped, in unlock order. Has a tab to the skin shop.
extends Control

## Emitted when a button is pressed. [param action] is the command name and [param arg] its argument, both handled by the game.
signal command(action: String, arg: String)


## The card scene, made once for every blade in [member Data.blade_order].
const CardScene := preload("res://ui/armory/blade_card.tscn")


## Makes one card for every blade and connects its [signal BladeCard.chosen] signal.
func _ready() -> void:
	for id in Data.blade_order:
		var card: Panel = CardScene.instantiate()
		card.blade_id = id
		card.chosen.connect(_on_chosen)
		$Scroll/Cards.add_child(card)


## Shows the gold and refreshes every card from [Save].
func refresh(_game) -> void:
	$Gold.text = "GOLD  %d" % Save.gold
	for card in $Scroll/Cards.get_children():
		card.refresh(Save)


## Asks the game to buy or equip the blade with the given [param id].
func _on_chosen(id: String) -> void:
	command.emit("blade", id)


## Switches to the skins tab.
func _on_tab_pressed() -> void:
	command.emit("go", "skins")


## Returns to the title screen.
func _on_back_pressed() -> void:
	command.emit("go", "title")
