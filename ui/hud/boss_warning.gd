## The alert shown when a boss wave starts. The text comes from the boss scene through [member Run.boss_warning]. It fades in and out, blinks the headline and scrolls the warning stripes.
extends Control


## Shows or hides the alert depending on [member Run.boss_warning_time], and fills in its texts, colour, fade and animation.
func refresh(_game) -> void:
	visible = Run.state == "play" and Run.boss_warning_time > 0.0
	if not visible:
		return
	var info: Dictionary = Run.boss_warning
	$Wave.text = info["label"]
	$BossName.text = info["name"]
	$BossName.add_theme_color_override("font_color", info["color"])
	$Description.text = info["description"]
	$Tip.text = "TIP: %s" % info["tip"]
	$Stronger.visible = info["cycle"] > 0
	var shown: float = Tuning.boss_warning_duration - Run.boss_warning_time
	# Fade in quickly, fade out at the end, and blink the headline.
	modulate.a = minf(1.0, minf(shown * 6.0, Run.boss_warning_time * 2.5))
	var steady: bool = not Save.flashes or fmod(shown, 0.5) < 0.34
	$Headline.modulate.a = 1.0 if steady else 0.35
	$TopStripes.position.x = fmod(shown * 90.0, 60.0) - 60.0
	$BottomStripes.position.x = -fmod(shown * 90.0, 60.0)
