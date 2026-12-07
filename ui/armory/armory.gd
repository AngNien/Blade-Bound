## The armory screen, listing every blade as a card that can be bought or equipped. Has a tab to the skin shop.
extends Control

## Emitted when a button is pressed. [param action] is the command name and [param arg] its argument, both handled by the game.
signal command(action: String, arg: String)


## Connects the [signal BladeCard.chosen] signal of every card.
func _ready() -> void:
	for card in $Scroll/Cards.get_children():
		card.chosen.connect(_on_chosen)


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
