extends Control

signal command(action: String, arg: String)

var menu_target := "title"


# The current mode supplies the text. See results() in scripts/modes.
func refresh(_game) -> void:
	var info: Dictionary = Run.mode.results()
	menu_target = Run.mode.menu_state()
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
	var bonus: int = Run.mode.reward_gold
	var gold := "+%d GOLD" % int(Run.run_gold)
	if bonus > 0:
		gold += "  +%d BONUS" % bonus
	$Gold.text = "TEST RUN - NOT SAVED" if Run.debug_run else gold
	var line := "+%d XP" % int(Run.run_xp)
	if Run.ranks_gained > 0:
		line += "   •   RANK %d!  +%d gold" % [Save.rank(), Run.rank_gold]
	$Xp.text = "" if Run.debug_run else line
	modulate.a = 0.0
	$RetryButton.hide()
	$MenuButton.hide()


func animate(_game) -> void:
	modulate.a = clampf((Run.state_time - 0.3) * 2.5, 0.0, 1.0)
	if Run.state_time > 0.6:
		$RetryButton.show()
		$MenuButton.show()


func _on_retry_pressed() -> void:
	command.emit("play", "")


func _on_menu_pressed() -> void:
	command.emit("go", menu_target)
