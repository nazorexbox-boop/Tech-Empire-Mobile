extends Node
class_name SoundFX

var _players: Array = []
var _streams: Dictionary = {}

func _ready() -> void:
	for i in range(4):
		var p := AudioStreamPlayer.new()
		p.volume_db = -8.0
		add_child(p)
		_players.append(p)

	_streams["beep"] = _make_tone(980.0, 0.075, 0.35)
	_streams["cash"] = _make_dual_tone(784.0, 1175.0, 0.16, 0.35)
	_streams["pickup"] = _make_tone(360.0, 0.09, 0.35)
	_streams["place"] = _make_tone(560.0, 0.09, 0.35)
	_streams["win"] = _make_dual_tone(660.0, 1320.0, 0.28, 0.40)
	_streams["error"] = _make_tone(210.0, 0.14, 0.30)

func play(snd_name: String) -> void:
	if not _streams.has(snd_name):
		return
	for p in _players:
		if not p.playing:
			p.stream = _streams[snd_name]
			p.play()
			return
	_players[0].stream = _streams[snd_name]
	_players[0].play()

func _make_tone(freq: float, duration: float, amp: float) -> AudioStreamWAV:
	var rate: int = 22050
	var count: int = int(rate * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in range(count):
		var t: float = float(i) / float(rate)
		var env: float = (1.0 - float(i) / float(count))
		var sample: float = sin(TAU * freq * t) * amp * env
		data.encode_s16(i * 2, clampi(int(sample * 32767.0), -32767, 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	return wav

func _make_dual_tone(f1: float, f2: float, duration: float, amp: float) -> AudioStreamWAV:
	var rate: int = 22050
	var count: int = int(rate * duration)
	var half: int = count / 2
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in range(count):
		var t: float = float(i) / float(rate)
		var f: float = f1 if i < half else f2
		var env: float = (1.0 - float(i) / float(count))
		var sample: float = sin(TAU * f * t) * amp * env
		data.encode_s16(i * 2, clampi(int(sample * 32767.0), -32767, 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	return wav
