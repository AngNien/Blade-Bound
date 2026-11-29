extends Control

signal command(action: String, arg: String)


func _ready() -> void:
	for card in $Scroll/Cards.get_children():
		card.chosen.connect(_on_chosen)


func refresh(game) -> void:
	$Gold.text = "GOLD  %d" % game.save.gold
	for card in $Scroll/Cards.get_children():
		card.refresh(game.save)


func _on_chosen(id: String) -> void:
	command.emit("blade", id)


func _on_back_pressed() -> void:
	command.emit("go", "title")
