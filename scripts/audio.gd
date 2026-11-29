# Sounds are the WAV files in res://audio. Select a child of scenes/audio.tscn
# to preview or replace a sound and to change its volume.
extends Node

var sfx_on := true
var music_on := false
var intensity := 0.0
var boss_mode := false


func _ready() -> void:
	# No WAV loop points: each music pass plays once and is then restarted.
	$MusicTheme.finished.connect(_restart_music, CONNECT_DEFERRED)
	$MusicBoss.finished.connect(_restart_music, CONNECT_DEFERRED)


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
	$MusicIntensity.volume_db = -60.0 if intensity <= 0.05 else lerpf(-20.0, -11.0, intensity)
