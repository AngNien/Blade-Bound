## Every perk and synergy in the game, and the ones you have discovered. Counts what has been found and refreshes each codex entry.
extends Control

## Emitted to ask the game to run [param action] with [param arg], e.g. [code]"go"[/code] with a screen name.
signal command(action: String, arg: String)


## Refreshes all perk and synergy entries from [code]Save[/code] and updates the discovered counts. The game argument is unused.
func refresh(_game) -> void:
	var found := 0
	var total := 0
	for entry in $Scroll/List.get_children():
		if not entry.has_method("refresh"):
			continue
		entry.refresh(Save)
		if "perk_id" in entry:
			total += 1
			if Save.discovered_perks.has(entry.perk_id):
				found += 1
	$Count.text = "PERKS  %d / %d   •   SYNERGIES  %d / %d" % [found, total,
		Save.discovered_synergies.size(), Data.SYNERGY_ORDER.size()]


## Emits [signal command] to go back to the [code]"more"[/code] screen.
func _on_back_pressed() -> void:
	command.emit("go", "more")
