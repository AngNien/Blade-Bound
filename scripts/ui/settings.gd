extends Control

signal command(action: String, arg: String)


func refresh(game) -> void:
	$SoundButton.text = "SOUND FX: %s" % ("ON" if game.save.sfx else "OFF")
	$MusicButton.text = "MUSIC: %s" % ("ON" if game.save.music else "OFF")


func _on_sound_pressed() -> void:
	command.emit("sfx", "")


func _on_music_pressed() -> void:
	command.emit("music", "")


func _on_back_pressed() -> void:
	command.emit("go", "title")
