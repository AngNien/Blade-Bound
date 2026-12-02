extends Control

signal command(action: String, arg: String)


func refresh(_game) -> void:
	$Count.text = "%d / %d unlocked" % [Save.unlocked.size(), Data.ACHIEVEMENTS.size()]
	for row in $Scroll/Rows.get_children():
		row.refresh(Save)


func _on_back_pressed() -> void:
	command.emit("go", "more")
