## Every perk in the game, and the ones you have discovered. Counts the discovered perks and refreshes each codex entry.
extends Control

## Emitted to ask the game to run [param action] with [param arg], e.g. [code]"go"[/code] with a screen name.
signal command(action: String, arg: String)


## Refreshes all entries from [code]Save[/code] and updates the discovered count. The game argument is unused.
func refresh(_game) -> void:
	var found := 0
	for entry in $Scroll/List.get_children():
		entry.refresh(Save)
		if Save.discovered_perks.has(entry.perk_id):
			found += 1
	$Count.text = "DISCOVERED  %d / %d" % [found, $Scroll/List.get_child_count()]


## Emits [signal command] to go back to the [code]"more"[/code] screen.
func _on_back_pressed() -> void:
	command.emit("go", "more")
