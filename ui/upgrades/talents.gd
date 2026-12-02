extends Control

signal command(action: String, arg: String)


func _ready() -> void:
	for row in $Rows.get_children():
		row.bought.connect(_on_bought)


func refresh(_game) -> void:
	$Points.text = "TALENT POINTS  %d" % Save.points_free()
	for row in $Rows.get_children():
		row.refresh(Save)


func _on_bought(id: String) -> void:
	command.emit("talent", id)


func _on_tab_pressed() -> void:
	command.emit("go", "upgrades")


func _on_back_pressed() -> void:
	command.emit("go", "title")
