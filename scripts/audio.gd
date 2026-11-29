# Every sound is synthesized at startup, so the project needs no audio files.
extends Node

const RATE := 22050

const VOICES_PER_SOUND := 3
const GUARD_SAMPLES := 64

var sfx_on := true
var music_on := false
var intensity := 0.0

var sounds := {}
var next_voice := {}
var music_base: AudioStreamPlayer
var music_lead: AudioStreamPlayer


func _ready() -> void:
	_add_sound("throw", _sweep(0.14, 900.0, 260.0, 0.55, 0.22))
	_add_sound("land", _sweep(0.12, 220.0, 60.0, 0.35, 0.45))
	_add_sound("kill", _sweep(0.16, 1300.0, 180.0, 0.45, 0.40))
	_add_sound("boom", _sweep(0.55, 120.0, 30.0, 0.65, 0.65))
	_add_sound("block", _sweep(0.10, 1800.0, 1500.0, 0.05, 0.30))
	_add_sound("shoot", _sweep(0.09, 500.0, 300.0, 0.10, 0.14))
	_add_sound("level", _sweep(0.45, 330.0, 1320.0, 0.0, 0.30))
	_add_sound("die", _sweep(0.80, 440.0, 40.0, 0.30, 0.55))


# Each player keeps one stream for its whole life; streams are never swapped.
func _add_sound(id: String, samples: PackedFloat32Array) -> void:
	var stream := _wav(samples)
	var list: Array = []
	for i in VOICES_PER_SOUND:
		var p := AudioStreamPlayer.new()
		p.stream = stream
		add_child(p)
		list.append(p)
	sounds[id] = list
	next_voice[id] = 0


func play(id: String, pitch := 1.0) -> void:
	if not sfx_on:
		return
	var index: int = next_voice[id]
	next_voice[id] = (index + 1) % VOICES_PER_SOUND
	var p: AudioStreamPlayer = sounds[id][index]
	p.pitch_scale = pitch
	p.play()


# Music never uses WAV loop points or tempo changes (the old version did both,
# and music was behind the silent exit). Each pass plays once, then restarts.
func set_music(enabled: bool) -> void:
	music_on = enabled
	if enabled:
		if music_base == null:
			music_base = _music_player(_wav(_loop_base()), -12.0)
			music_lead = _music_player(_wav(_loop_lead()), -60.0)
			music_base.finished.connect(_restart_music, CONNECT_DEFERRED)
		_restart_music()
	elif music_base != null:
		music_base.stop()
		music_lead.stop()


func _restart_music() -> void:
	if not music_on:
		return
	_apply_intensity()
	music_base.play()
	music_lead.play()


# 0 to 1: the lead layer fades in as waves get harder.
func set_intensity(value: float) -> void:
	intensity = value
	if music_lead != null:
		_apply_intensity()


func _apply_intensity() -> void:
	music_lead.volume_db = -60.0 if intensity <= 0.05 else lerpf(-26.0, -14.0, intensity)


func _music_player(stream: AudioStreamWAV, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = db
	add_child(p)
	return p


func _sweep(length: float, f0: float, f1: float, noise: float, volume: float) -> PackedFloat32Array:
	var count := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(count)
	var phase := 0.0
	for i in count:
		var t := float(i) / count
		phase += lerpf(f0, f1, t) / RATE
		var tone := sin(phase * TAU)
		var env := pow(1.0 - t, 2.0) * minf(1.0, i / 60.0)
		out[i] = lerpf(tone, randf_range(-1.0, 1.0), noise) * env * volume
	return out


# Two bars at 120 BPM: kick, hat and a pulsing bass.
func _loop_base() -> PackedFloat32Array:
	var count := RATE * 4
	var out := PackedFloat32Array()
	out.resize(count)
	var notes := [55.0, 55.0, 65.41, 49.0]
	for i in count:
		var t := float(i) / RATE
		var beat := fmod(t, 0.5)
		var kick := sin(TAU * (45.0 * beat + 6.0 * (1.0 - exp(-beat * 30.0)))) * exp(-beat * 14.0)
		var off := fmod(t + 0.25, 0.5)
		var hat := randf_range(-1.0, 1.0) * exp(-off * 70.0)
		var step := fmod(t, 0.25)
		var freq: float = notes[int(t) % 4]
		var saw := fmod(t * freq, 1.0) * 2.0 - 1.0
		var bass := saw * exp(-step * 9.0) * minf(1.0, step * 300.0)
		out[i] = kick * 0.7 + hat * 0.12 + bass * 0.25
	return out


func _loop_lead() -> PackedFloat32Array:
	var count := RATE * 4
	var out := PackedFloat32Array()
	out.resize(count)
	var notes := [440.0, 523.25, 659.25, 880.0, 659.25, 523.25, 783.99, 659.25]
	for i in count:
		var t := float(i) / RATE
		var step := fmod(t, 0.125)
		var freq: float = notes[int(t / 0.125) % notes.size()]
		var square := 1.0 if fmod(t * freq, 1.0) < 0.5 else -1.0
		out[i] = square * exp(-step * 22.0) * minf(1.0, step * 400.0) * 0.3
	return out


func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	# Silent padding after the end, so playback never reads right at the buffer edge.
	bytes.resize((samples.size() + GUARD_SAMPLES) * 2)
	bytes.fill(0)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	return wav
