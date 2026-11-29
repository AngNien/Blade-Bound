extends Control

signal command(action: String, arg: String)


func _ready() -> void:
	for card in $Cards.get_children():
		card.picked.connect(_on_picked)


func refresh(game) -> void:
	var cards := $Cards.get_children()
	for i in cards.size():
		cards[i].visible = i < game.choices.size()
		if cards[i].visible:
			var id: String = game.choices[i]
			cards[i].refresh(id, game.perk(id))
			cards[i].disabled = true
	# A short delay stops accidental picks.
	var tween := create_tween()
	tween.tween_interval(0.45)
	tween.tween_callback(_enable_cards)


func _enable_cards() -> void:
	for card in $Cards.get_children():
		card.disabled = false


func _on_picked(id: String) -> void:
	command.emit("perk", id)
