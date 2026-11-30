# Sounds are the WAV files in res://audio. Select a child of scenes/audio.tscn
# to preview or replace a sound and to change its volume.
extends Node

var sfx_on := true
var music_on := true
var intensity := 0.0
var boss_mode := false
# Player settings, from 0 to 1. They scale the volumes set in the scene.
var sfx_volume := 1.0
var music_volume := 1.0
var _scene_volumes := {}


func _ready() -> void:
	for child in get_children():
		_scene_volumes[child.name] = child.volume_db
	# No WAV loop points: each music pass plays once and is then restarted.
	$MusicTheme.finished.connect(_restart_music, CONNECT_DEFERRED)
	$MusicBoss.finished.connect(_restart_music, CONNECT_DEFERRED)


func set_volumes(sfx: float, music: float) -> void:
	sfx_volume = sfx
	music_volume = music
	for child in get_children():
		if not child.name.begins_with("Music"):
			child.volume_db = _scene_volumes[child.name] + _gain(sfx_volume)
	$MusicTheme.volume_db = _scene_volumes[&"MusicTheme"] + _gain(music_volume)
	$MusicBoss.volume_db = _scene_volumes[&"MusicBoss"] + _gain(music_volume)
	_apply_intensity()


# Decibels to add for a 0 to 1 slider. Zero is silent.
func _gain(amount: float) -> float:
	return linear_to_db(amount) if amount > 0.001 else -80.0


# "kill" plays the child named "Kill", and so on.
func play(id: String, pitch := 1.0) -> void:
	if not sfx_on:
		return
	var player: AudioStreamPlayer = get_node(id.capitalize())
	player.pitch_scale = pitch
	player.play()


func set_music(enabled: bool) -> void:
	music_on = enabled
	if enabled:
		_restart_music()
	else:
		_stop_music()


func set_boss_music(enabled: bool) -> void:
	if boss_mode == enabled:
		return
	boss_mode = enabled
	if music_on:
		_restart_music()


# 0 to 1: the arpeggio and melody layer fades in as waves get harder.
func set_intensity(value: float) -> void:
	intensity = value
	_apply_intensity()


func _stop_music() -> void:
	$MusicTheme.stop()
	$MusicIntensity.stop()
	$MusicBoss.stop()


func _restart_music() -> void:
	if not music_on:
		return
	_stop_music()
	if boss_mode:
		$MusicBoss.play()
	else:
		_apply_intensity()
		# Both layers are the same length, so they stay together.
		$MusicTheme.play()
		$MusicIntensity.play()


func _apply_intensity() -> void:
	var level := -60.0 if intensity <= 0.05 else lerpf(-20.0, -11.0, intensity)
	$MusicIntensity.volume_db = level + _gain(music_volume)
