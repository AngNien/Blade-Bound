extends Control

signal command(action: String, arg: String)

const Data = preload("res://scripts/data.gd")


func refresh(game) -> void:
	$Count.text = "%d / %d unlocked" % [game.save.unlocked.size(), Data.ACHIEVEMENTS.size()]
	for row in $Scroll/Rows.get_children():
		row.refresh(game.save)


func _on_back_pressed() -> void:
	command.emit("go", "title")
