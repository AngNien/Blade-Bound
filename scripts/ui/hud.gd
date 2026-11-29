extends Control

signal command(action: String, arg: String)

## How long the "how to play" text stays at the start of a run.
@export var tutorial_seconds := 5.0


func refresh(game) -> void:
	$Score.text = str(game.score)
	$Wave.text = game.mode.hud_wave(game)
	$Goal.text = game.mode.hud_goal(game)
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
	var tutorial_left: float = tutorial_seconds - game.play_time
	$Tutorial.visible = tutorial_left > 0.0
	$Tutorial.modulate.a = clampf(tutorial_left, 0.0, 1.0)


func _on_pause_pressed() -> void:
	command.emit("pause", "")
