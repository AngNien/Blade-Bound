# Every perk in the game, and the ones you have discovered.
extends Control

signal command(action: String, arg: String)


func refresh(game) -> void:
	var found := 0
	for entry in $Scroll/List.get_children():
		entry.refresh(game.save)
		if game.save.discovered_perks.has(entry.perk_id):
			found += 1
	$Count.text = "DISCOVERED  %d / %d" % [found, $Scroll/List.get_child_count()]


func _on_back_pressed() -> void:
	command.emit("go", "more")
