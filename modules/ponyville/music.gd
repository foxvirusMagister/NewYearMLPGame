extends Node
## A small score sequencer. Notes ring out across bar lines and changes of place.

const RATE := 22050
# Tempo, beats per bar, tonic, phrase (scale degrees, -1 is a rest).
const SCORES := {
	&"ball": [90, 3, 65, [0, 2, 4, 7, 6, 4, 5, 3, 1, 2, 4, 1]],
	&"ponyville": [84, 3, 62, [0, 2, 4, 1, -1, 2, 3, 5, 4, 2, 1, -1]],
	&"orchard": [72, 2, 60, [2, 4, 5, 3, 2, -1, 0, 1, 4, 3, 2, -1]],
	&"school": [92, 4, 65, [0, 1, 3, 2, 4, -1, 3, 2, 1, 2, 4, -1, 3, 1, 0, -1]],
	&"forest": [60, 4, 60, [4, -1, 5, 7, 2, -1, -1, -1, 1, 2, 4, -1, 2, -1, -1, -1]],
	&"clouds": [96, 2, 65, [0, 2, 4, 7, 9, 8, 7, -1, 5, 4, 2, -1]],
	&"hope": [88, 4, 62, [2, -1, 4, 5, 6, 5, 3, -1, 1, 0, 2, 5, 4, -1, 3, 1]],
	&"crystal": [66, 3, 57, [0, -1, 4, 7, -1, 5, 4, 3, -1, 1, -1, -1]],
}
const MAJOR := [0, 2, 4, 5, 7, 9, 11]
const MINOR := [0, 2, 3, 5, 7, 8, 10]
const BASS := [0, 5, 3, 4, 2, 5, 1, 4]

class Voice extends AudioStreamPlayer:
	var effect: bool
	var gain: float


var music := 0.6:
	set(value):
		music = clampf(value, 0.0, 1.0)
		_update_volume(false)
var sounds := 0.8:
	set(value):
		sounds = clampf(value, 0.0, 1.0)
		_update_volume(true)
var region := &"ponyville"
var host := &"":
	set(value):
		if host != value and (value == &"ball" or host == &"ball"):
			_step = 0
			_wait = 0.0
		host = value
var active := false:
	set(value):
		active = value
		if not active:
			for voice in _voices:
				voice.stop()
var _voices: Array[Voice] = []
var _tones: Array[AudioStreamWAV] = []
var _step := 0
var _wait := 0.0
var _next := 0


func _ready() -> void:
	for i in 12:
		var player := Voice.new()
		add_child(player)
		_voices.append(player)


func _update_volume(effect: bool) -> void:
	var volume := sounds if effect else music
	for voice in _voices:
		if voice.effect == effect and voice.playing:
			if volume > 0.0:
				voice.volume_linear = voice.gain * volume
			else:
				voice.stop()


func _tone(kind: int) -> AudioStreamWAV:
	var wave := AudioStreamWAV.new()
	wave.mix_rate = RATE
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	var data := PackedByteArray()
	data.resize(3 * RATE)
	for i in data.size() / 2:
		var t := float(i) / RATE
		var phase := TAU * 261.6256 * t
		var value := sin(phase) + 0.19 * sin(phase * (2.0 + kind * 0.5)) * exp(-4.0 * t)
		var envelope := minf(1, t * 90) * exp(-(3.3 + kind) * t) * minf(1, (1.5 - t) * 9)
		data.encode_s16(i * 2, int(24000 * value * envelope))
	wave.data = data
	return wave


func _play(pitch: int, gain: float, tone: int, effect := false) -> void:
	var volume := sounds if effect else music
	if not active or volume <= 0 or DisplayServer.get_name() == "headless":
		return
	if _tones.is_empty():
		for kind in 3:
			_tones.append(_tone(kind))
	var voice := _voices[_next]
	voice.effect = effect
	voice.gain = gain
	_next = (_next + 1) % _voices.size()
	voice.stream = _tones[tone]
	voice.volume_linear = gain * volume
	voice.pitch_scale = pow(2.0, (pitch - 60) / 12.0)
	voice.play()


func note(pitch: int) -> void:
	_play(pitch, 0.32, 2, true)


func set_region(area: StringName) -> void:
	host = &""
	if region != area:
		region = area
		_step = 0
		_wait = 0


func _process(delta: float) -> void:
	if not active or music <= 0 or host in [&"sweetie_belle", &"maud_pie", &"granny_smith"]:
		return
	_wait -= delta
	if _wait > 0:
		return
	var score: Array = SCORES[&"ball" if host == &"ball" else region]
	var beats: int = score[1]
	var tonic: int = score[2]
	var phrase: Array = score[3]
	var scale := MINOR if region == &"crystal" else MAJOR
	var bar := _step / beats
	var chord: int = BASS[bar % BASS.size()]
	var variation: int = WorldCatalog.HOSTS[region].find(host) + 1
	if _step % beats == 0:
		_play(tonic - 12 + scale[chord], 0.22, 0)
	else:
		_play(tonic + scale[(chord + 2) % 7], 0.09, 2)
	var degree: int = phrase[_step % phrase.size()]
	if degree >= 0:
		degree += [0, 2, 1, 0][(_step / phrase.size()) % 4]
		if variation > 0 and _step % beats == 0:
			degree += variation % 3
		_play(tonic + scale[degree % 7] + 12 * (degree / 7), 0.23, variation % 3)
	_step = (_step + 1) % (phrase.size() * 8)
	_wait += 60.0 / score[0]
