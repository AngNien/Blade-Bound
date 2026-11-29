extends Control

signal command(action: String, arg: String)


func refresh(game) -> void:
	$Score.text = str(game.score)
	$Best.text = "NEW BEST!" if game.new_best else "BEST  %d" % game.save.best
	$Stats.text = "Wave %d   •   %d kills   •   Level %d" % [game.wave, game.kills, game.level]
	$Gold.text = "TEST RUN - NOT SAVED" if game.debug_run else "+%d GOLD" % int(game.run_gold)
	var line := "+%d XP" % int(game.run_xp)
	if game.ranks_gained > 0:
		line += "   •   RANK %d!  +%d gold" % [game.save.rank(), game.rank_gold]
	$Xp.text = "" if game.debug_run else line
	modulate.a = 0.0
	$RetryButton.hide()
	$MenuButton.hide()


func animate(game) -> void:
	modulate.a = clampf((game.state_time - 0.3) * 2.5, 0.0, 1.0)
	if game.state_time > 0.6:
		$RetryButton.show()
		$MenuButton.show()


func _on_retry_pressed() -> void:
	command.emit("play", "")


func _on_menu_pressed() -> void:
	command.emit("go", "title")
