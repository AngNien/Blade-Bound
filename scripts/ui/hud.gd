extends Control

signal command(action: String, arg: String)


func refresh(game) -> void:
	$Score.text = str(game.score)
	$Wave.text = "WAVE %d" % game.wave
	$Level.text = "LV %d" % game.level
	$Gold.text = "GOLD %d" % int(game.run_gold)
	$PauseButton.visible = game.state == "play"
	for i in $Health.get_child_count():
		var pip: ColorRect = $Health.get_child(i)
		pip.visible = i < game.max_hp
		pip.color = Color(1.0, 0.2, 0.55) if i < game.hp else Color(1, 1, 1, 0.15)
	$Combo.visible = game.combo >= 2
	$ComboBar.visible = game.combo >= 2
	$Combo.text = "COMBO %d   x%d" % [game.combo, game.multiplier()]
	$ComboBar.value = clampf(game.combo_timer / game.combo_time(), 0.0, 1.0)
	$XpBar.value = float(game.xp) / game.xp_needed()
	$FocusBar.value = game.focus
	$Banner.visible = game.banner_time > 0.0
	$Banner.modulate.a = minf(1.0, game.banner_time * 2.0)
	$Banner/Title.text = game.banner
	$Banner/Tip.text = game.banner_tip
	$Tutorial.visible = game.wave <= 1 and game.kills < 4


func _on_pause_pressed() -> void:
	command.emit("pause", "")
