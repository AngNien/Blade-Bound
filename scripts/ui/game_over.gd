extends Control

signal command(action: String, arg: String)

var menu_target := "title"


# The current mode supplies the text. See results() in scripts/modes.
func refresh(game) -> void:
	var info: Dictionary = game.mode.results(game)
	menu_target = game.mode.menu_state()
	$Title.text = info["title"]
	$Score.text = info["score"]
	$Best.text = info["best"]
	$Stats.text = info["stats"]
	$Detail.text = info["detail"]
	$RetryButton.text = info["retry"]
	$MenuButton.text = info["menu"]
	var stars: int = info["stars"]
	$Stars.visible = stars >= 0
	if stars >= 0:
		for k in 3:
			var star: Polygon2D = $Stars.get_node("Star%d" % k)
			star.color = Color(1.0, 0.85, 0.3) if stars & (1 << k) else Color(1, 1, 1, 0.18)
	var bonus: int = game.mode.reward_gold
	var gold := "+%d GOLD" % int(game.run_gold)
	if bonus > 0:
		gold += "  +%d BONUS" % bonus
	$Gold.text = "TEST RUN - NOT SAVED" if game.debug_run else gold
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
	command.emit("go", menu_target)
