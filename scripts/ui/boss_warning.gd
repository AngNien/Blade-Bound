# The alert shown when a boss wave starts. The text comes from the boss scene.
extends Control


func refresh(game) -> void:
	visible = game.state == "play" and game.boss_warning_time > 0.0
	if not visible:
		return
	var info: Dictionary = game.boss_warning
	$Wave.text = info["label"]
	$BossName.text = info["name"]
	$BossName.add_theme_color_override("font_color", info["color"])
	$Description.text = info["description"]
	$Tip.text = "TIP: %s" % info["tip"]
	$Stronger.visible = info["cycle"] > 0
	var shown: float = game.boss_warning_duration - game.boss_warning_time
	# Fade in quickly, fade out at the end, and blink the headline.
	modulate.a = minf(1.0, minf(shown * 6.0, game.boss_warning_time * 2.5))
	var steady: bool = not game.save.flashes or fmod(shown, 0.5) < 0.34
	$Headline.modulate.a = 1.0 if steady else 0.35
	$TopStripes.position.x = fmod(shown * 90.0, 60.0) - 60.0
	$BottomStripes.position.x = -fmod(shown * 90.0, 60.0)
