## Autoload that plays all sound effects and the music. Every sound is a WAV child node of audio/audio.tscn;
## select a child there to preview or replace a sound and to change its volume.
extends Node

## Whether sound effects play. When [code]false[/code], [method play] does nothing.
var sfx_on := true
## Whether music is enabled. Changed through [method set_music].
var music_on := true
## Current music intensity from 0 to 1, set by [method set_intensity]. Controls the volume of the arpeggio and melody layer.
var intensity := 0.0
## Whether the boss music is selected instead of the normal theme. Changed through [method set_boss_music].
var boss_mode := false
## Player sound effect volume from 0 to 1. It scales the volumes set in the scene.
var sfx_volume := 1.0
## Player music volume from 0 to 1. It scales the volumes set in the scene.
var music_volume := 1.0
## Maps each child node name to the [member AudioStreamPlayer.volume_db] it has in the scene, recorded in [method _ready].
var _scene_volumes := {}


## Records the scene volumes of all children and restarts each music track when it finishes.
func _ready() -> void:
	for child in get_children():
		_scene_volumes[child.name] = child.volume_db
	# No WAV loop points: each music pass plays once and is then restarted.
	$MusicTheme.finished.connect(_restart_music, CONNECT_DEFERRED)
	$MusicBoss.finished.connect(_restart_music, CONNECT_DEFERRED)


## Sets the sound effect and music volumes, each from 0 to 1, and applies them on top of the scene volumes.
func set_volumes(sfx: float, music: float) -> void:
	sfx_volume = sfx
	music_volume = music
	for child in get_children():
		if not child.name.begins_with("Music"):
			child.volume_db = _scene_volumes[child.name] + _gain(sfx_volume)
	$MusicTheme.volume_db = _scene_volumes[&"MusicTheme"] + _gain(music_volume)
	$MusicBoss.volume_db = _scene_volumes[&"MusicBoss"] + _gain(music_volume)
	_apply_intensity()


## Returns the decibels to add for a 0 to 1 slider [param amount]. Zero (or nearly) is silent, at -80 dB.
func _gain(amount: float) -> float:
	return linear_to_db(amount) if amount > 0.001 else -80.0


## Plays a sound effect if [member sfx_on] is set. [param id] names the child node in lowercase, so [code]"kill"[/code] plays the child named [code]Kill[/code]. [param pitch] is the pitch scale.
func play(id: String, pitch := 1.0) -> void:
	if not sfx_on:
		return
	var player: AudioStreamPlayer = get_node(id.capitalize())
	player.pitch_scale = pitch
	player.play()


## Turns the music on or off. Turning it on restarts it.
func set_music(enabled: bool) -> void:
	music_on = enabled
	if enabled:
		_restart_music()
	else:
		_stop_music()


## Switches between the boss music and the normal theme. Restarts the music if it is on and the mode changed.
func set_boss_music(enabled: bool) -> void:
	if boss_mode == enabled:
		return
	boss_mode = enabled
	if music_on:
		_restart_music()


## Sets the music intensity from 0 to 1: the arpeggio and melody layer fades in as waves get harder.
func set_intensity(value: float) -> void:
	intensity = value
	_apply_intensity()


## Stops all three music players.
func _stop_music() -> void:
	$MusicTheme.stop()
	$MusicIntensity.stop()
	$MusicBoss.stop()


## Restarts the music from the beginning, using the boss track in boss mode or the theme and intensity layers otherwise. Does nothing if the music is off.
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


## Sets the volume of the intensity layer from [member intensity] and [member music_volume]. It is muted at very low intensity.
func _apply_intensity() -> void:
	var level := -60.0 if intensity <= 0.05 else lerpf(-20.0, -11.0, intensity)
	$MusicIntensity.volume_db = level + _gain(music_volume)
