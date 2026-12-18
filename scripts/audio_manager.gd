extends Node
## Audio 100 % procedural: efectos y música generados por código
## (ondas senoidales con envolvente). Sin archivos de audio externos.

var muted: bool = false
var _players: Array[AudioStreamPlayer] = []
var _music_player: AudioStreamPlayer
var _streams: Dictionary = {}
const SAMPLE_RATE := 22050


func _ready() -> void:
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_music_player = AudioStreamPlayer.new()
	_music_player.volume_db = -16.0
	add_child(_music_player)
	_build_streams()


func _tone(freqs: Array, note_len: float, volume: float = 0.5, decay: float = 6.0) -> AudioStreamWAV:
	var frames := int(SAMPLE_RATE * note_len * freqs.size())
	var data := PackedByteArray()
	data.resize(frames * 2)
	for i in frames:
		var t := float(i) / SAMPLE_RATE
		var idx := mini(int(t / note_len), freqs.size() - 1)
		var local_t := t - idx * note_len
		var freq := float(freqs[idx])
		var env := exp(-decay * local_t)
		var sample := sin(TAU * freq * t) * env * volume
		sample += 0.3 * sin(TAU * freq * 2.0 * t) * env * volume
		var v := int(clampf(sample, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, v)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.data = data
	return stream


func _build_streams() -> void:
	_streams["catch"] = _tone([660.0, 880.0], 0.07, 0.45)
	_streams["golden"] = _tone([880.0, 1174.0, 1568.0], 0.09, 0.5)
	_streams["bad"] = _tone([220.0, 155.0], 0.16, 0.55, 4.0)
	_streams["wasp"] = _tone([1400.0, 1100.0, 1400.0], 0.06, 0.35, 8.0)
	_streams["click"] = _tone([520.0], 0.05, 0.35)
	_streams["coin"] = _tone([988.0, 1319.0], 0.08, 0.45)
	_streams["gameover"] = _tone([523.0, 440.0, 349.0, 262.0], 0.22, 0.5, 3.0)
	_streams["win"] = _tone([523.0, 659.0, 784.0, 1047.0], 0.14, 0.5, 3.0)
	_streams["combo"] = _tone([784.0, 988.0, 1175.0], 0.06, 0.45)
	# Música: arpegio alegre en Do mayor, bucle de 8 segundos.
	var notes := [262.0, 330.0, 392.0, 523.0, 392.0, 330.0, 294.0, 392.0,
		262.0, 330.0, 392.0, 523.0, 587.0, 523.0, 392.0, 330.0]
	var music := _tone(notes, 0.5, 0.32, 2.2)
	music.loop_mode = AudioStreamWAV.LOOP_FORWARD
	music.loop_begin = 0
	music.loop_end = int(SAMPLE_RATE * 8.0)
	_streams["music"] = music


func play(name: String) -> void:
	if muted or not _streams.has(name):
		return
	for p in _players:
		if not p.playing:
			p.stream = _streams[name]
			p.play()
			return


func start_music() -> void:
	if muted:
		return
	if not _music_player.playing:
		_music_player.stream = _streams["music"]
		_music_player.play()


func stop_music() -> void:
	_music_player.stop()


func set_muted(value: bool) -> void:
	muted = value
	if muted:
		stop_music()
