## The in-run heads-up display: score, wave, goal, level, gold, health pips, combo, XP and focus bars, the banner and the tutorial text.
extends Control

## Emitted when a button is pressed. [param action] is the command name and [param arg] its argument, both handled by the game.
signal command(action: String, arg: String)

## How long the "how to play" text stays at the start of a run.
@export var tutorial_seconds := 5.0


## Updates every HUD element from the current values in [Run].
func refresh(_game) -> void:
	$Score.text = str(Run.score)
	$Wave.text = Run.mode.hud_wave()
	$Goal.text = Run.mode.hud_goal()
	$Level.text = "LV %d" % Run.level
	$Gold.text = "GOLD %d" % int(Run.run_gold)
	$PauseButton.visible = Run.state == "play"
	for i in $Health.get_child_count():
		var pip: ColorRect = $Health.get_child(i)
		pip.visible = i < Run.max_hp
		pip.color = Color(1.0, 0.2, 0.55) if i < Run.hp else Color(1, 1, 1, 0.15)
	$Combo.visible = Run.combo >= 2
	$ComboBar.visible = Run.combo >= 2
	$Combo.text = "COMBO %d   x%d" % [Run.combo, Run.multiplier()]
	$ComboBar.value = clampf(Run.combo_timer / Run.combo_time(), 0.0, 1.0)
	$XpBar.value = float(Run.xp) / Run.xp_needed()
	$FocusBar.value = Run.focus
	$Banner.visible = Run.banner_time > 0.0
	$Banner.modulate.a = minf(1.0, Run.banner_time * 2.0)
	$Banner/Title.text = Run.banner
	$Banner/Tip.text = Run.banner_tip
	var tutorial_left: float = tutorial_seconds - Run.play_time
	$Tutorial.visible = tutorial_left > 0.0
	$Tutorial.modulate.a = clampf(tutorial_left, 0.0, 1.0)


## Asks the game to pause when the pause button is pressed.
func _on_pause_pressed() -> void:
	command.emit("pause", "")
