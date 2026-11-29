extends Control

signal command(action: String, arg: String)

var delay: Tween


func _ready() -> void:
	for card in $Cards.get_children():
		card.picked.connect(_on_picked)


func refresh(game) -> void:
	$RerollButton.visible = game.rerolls > 0
	$RerollButton.text = "REROLL (%d)" % game.rerolls
	$RerollButton.disabled = true
	var cards := $Cards.get_children()
	for i in cards.size():
		cards[i].visible = i < game.choices.size()
		if cards[i].visible:
			var id: String = game.choices[i]
			cards[i].refresh(id, game.perk(id))
			cards[i].disabled = true
	# A short delay stops accidental picks.
	if delay:
		delay.kill()
	delay = create_tween()
	delay.tween_interval(0.45)
	delay.tween_callback(_enable_cards)


func _on_reroll_pressed() -> void:
	command.emit("reroll", "")


func _enable_cards() -> void:
	$RerollButton.disabled = false
	for card in $Cards.get_children():
		card.disabled = false


func _on_picked(id: String) -> void:
	command.emit("perk", id)
