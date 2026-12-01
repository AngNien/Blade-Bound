extends Control

signal command(action: String, arg: String)

# Where BACK goes: the More menu, or the pause menu during a run.
var _back := "more"


func refresh(game) -> void:
	var save = game.save
	_back = game.settings_back
	_show_toggle($MusicButton, save.music)
	_show_toggle($SoundButton, save.sfx)
	_show_toggle($FlashButton, save.flashes)
	_show_toggle($ScoreButton, save.score_numbers)
	_show_toggle($FpsButton, save.show_fps)
	# "no_signal" so that showing a value doesn't count as changing it.
	$MusicSlider.set_value_no_signal(save.music_volume)
	$SfxSlider.set_value_no_signal(save.sfx_volume)
	$ShakeSlider.set_value_no_signal(save.shake_amount)
	$AimSlider.set_value_no_signal(save.aim_sensitivity)
	$RotationSlider.set_value_no_signal(save.aim_rotation)
	$ShakeValue.text = "%d%%" % roundi(save.shake_amount * 100.0)
	$AimValue.text = "%d%%" % roundi(save.aim_sensitivity * 100.0)
	$RotationValue.text = "%d%%" % roundi(save.aim_rotation * 100.0)


func _show_toggle(button: Button, on: bool) -> void:
	button.text = "ON" if on else "OFF"
	button.modulate = Color.WHITE if on else Color(1, 1, 1, 0.5)


# "key" is the name of the setting in scripts/save.gd.
func _on_toggle_pressed(key: String) -> void:
	command.emit("toggle", key)


func _on_slider_changed(value: float, key: String) -> void:
	command.emit("slider", "%s:%.2f" % [key, value])


func _on_sfx_drag_ended(_changed: bool) -> void:
	command.emit("preview_sound", "")


func _on_reset_pressed() -> void:
	command.emit("reset_settings", "")


func _on_back_pressed() -> void:
	command.emit("go", _back)
