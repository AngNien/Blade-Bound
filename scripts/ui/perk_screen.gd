extends Control

signal command(action: String, arg: String)

var delay: Tween


func _ready() -> void:
	for card in $Cards.get_children():
		card.picked.connect(_on_picked)


func refresh(_game) -> void:
	$RerollButton.visible = Run.rerolls > 0
	$RerollButton.text = "REROLL (%d)" % Run.rerolls
	$RerollButton.disabled = true
	var cards := $Cards.get_children()
	for i in cards.size():
		cards[i].visible = i < Run.choices.size()
		if cards[i].visible:
			var id: String = Run.choices[i]
			cards[i].refresh(id, Run.perk(id))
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
