extends Control

signal command(action: String, arg: String)


func _ready() -> void:
	for row in $Rows.get_children():
		row.bought.connect(_on_bought)


func refresh(game) -> void:
	$Gold.text = "GOLD  %d" % game.save.gold
	for row in $Rows.get_children():
		row.refresh(game.save)
	var points: int = game.save.points_free()
	$TalentsTab.text = "TALENTS (%d)" % points if points > 0 else "TALENTS"


func _on_bought(id: String) -> void:
	command.emit("buy", id)


func _on_tab_pressed() -> void:
	command.emit("go", "talents")


func _on_back_pressed() -> void:
	command.emit("go", "title")
