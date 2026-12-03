## The settings screen: sound, flash, score number and FPS toggles, and sliders for volume, screen shake and aiming.
extends Control

## Emitted when a button is pressed. [param action] is the command name and [param arg] its argument, both handled by the game.
signal command(action: String, arg: String)

## Where BACK goes: the More menu, or the pause menu during a run.
var _back := "more"


## Shows the saved settings in the toggles, sliders and percentage labels, and takes the back target from [code]game.settings_back[/code].
func refresh(game) -> void:
	var save = Save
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


## Shows [param button] as ON or OFF according to [param on], dimming it when off.
func _show_toggle(button: Button, on: bool) -> void:
	button.text = "ON" if on else "OFF"
	button.modulate = Color.WHITE if on else Color(1, 1, 1, 0.5)


## Asks the game to toggle a setting. [param key] is the name of the setting in [code]core/save.gd[/code].
func _on_toggle_pressed(key: String) -> void:
	command.emit("toggle", key)


## Asks the game to set a slider setting. [param key] names the setting and [param value] is sent with two decimals as [code]"key:value"[/code].
func _on_slider_changed(value: float, key: String) -> void:
	command.emit("slider", "%s:%.2f" % [key, value])


## Plays a preview sound when the sound effects slider is released.
func _on_sfx_drag_ended(_changed: bool) -> void:
	command.emit("preview_sound", "")


## Resets the settings to their defaults.
func _on_reset_pressed() -> void:
	command.emit("reset_settings", "")


## Goes back to the screen stored in [code]_back[/code].
func _on_back_pressed() -> void:
	command.emit("go", _back)
