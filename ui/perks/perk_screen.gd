## The level-up screen where the player picks one of the offered perks, or rerolls the offer. Choices come from [code]Run[/code].
extends Control

## Emitted to ask the game to run [param action] with [param arg], e.g. [code]"go"[/code] with a screen name.
signal command(action: String, arg: String)

## Tween that keeps the cards and reroll button disabled for a short time after the screen is shown.
var delay: Tween


## Connects every card's [signal picked] signal to [method _on_picked].
func _ready() -> void:
	for card in $Cards.get_children():
		card.picked.connect(_on_picked)


## Fills the cards from [code]Run.choices[/code], shows the reroll button with the rerolls left, and enables input again after a short delay. The game argument is unused.
func refresh(_game) -> void:
	$RerollButton.visible = Run.rerolls > 0
	$RerollButton.text = "REROLL (%d)" % Run.rerolls
	$RerollButton.disabled = true
	var cards := $Cards.get_children()
	for i in cards.size():
		cards[i].visible = i < Run.choices.size()
		if cards[i].visible:
			var id: String = Run.choices[i]
			cards[i].refresh(id, Run.taken(id))
			cards[i].disabled = true
	# A short delay stops accidental picks.
	if delay:
		delay.kill()
	delay = create_tween()
	delay.tween_interval(0.45)
	delay.tween_callback(_enable_cards)


## Emits [signal command] with [code]"reroll"[/code].
func _on_reroll_pressed() -> void:
	command.emit("reroll", "")


## Enables the reroll button and all cards once the pick delay has passed.
func _enable_cards() -> void:
	$RerollButton.disabled = false
	for card in $Cards.get_children():
		card.disabled = false


## Called when a card is picked; emits [signal command] with [code]"perk"[/code] and the perk [param id].
func _on_picked(id: String) -> void:
	command.emit("perk", id)
