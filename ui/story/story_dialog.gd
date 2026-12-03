## Shows one line of story at a time. The lines, title and position come from the game's dialog state.
extends Control

## Emitted to ask the game to run [param action] with [param arg], e.g. [code]"go"[/code] with a screen name.
signal command(action: String, arg: String)


## Shows the current dialog line from [param game]: speaker, text, portrait colour, line counter and the button label (NEXT, CONTINUE, or FIGHT when the next step is a run). Does nothing if the index is past the last line.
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


## Emits [signal command] with [code]"dialog_next"[/code].
func _on_next_pressed() -> void:
	command.emit("dialog_next", "")


## Emits [signal command] with [code]"dialog_skip"[/code].
func _on_skip_pressed() -> void:
	command.emit("dialog_skip", "")
