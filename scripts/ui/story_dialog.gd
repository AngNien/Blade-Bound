# Shows one line of story at a time.
extends Control

signal command(action: String, arg: String)

const Story = preload("res://scripts/modes/story_data.gd")


func refresh(game) -> void:
	if game.dialog_index >= game.dialog_lines.size():
		return
	var line: Array = game.dialog_lines[game.dialog_index]
	var color: Color = Story.SPEAKERS.get(line[0], Color.WHITE)
	$Title.text = game.dialog_title
	$Box/Speaker.text = line[0]
	$Box/Speaker.add_theme_color_override("font_color", color)
	$Box/Line.text = line[1]
	$Portrait.color = color
	$Count.text = "%d / %d" % [game.dialog_index + 1, game.dialog_lines.size()]
	var last: bool = game.dialog_index == game.dialog_lines.size() - 1
	if not last:
		$NextButton.text = "NEXT"
	elif game.dialog_next == "run":
		$NextButton.text = "FIGHT"
	else:
		$NextButton.text = "CONTINUE"


func _on_next_pressed() -> void:
	command.emit("dialog_next", "")


func _on_skip_pressed() -> void:
	command.emit("dialog_skip", "")
