extends Node
## Autoload "Sfx": every sound in DeepRoom is synthesised here at start-up,
## so the project needs no external audio files (no licensing issues).
## HCI: Feedback - each important action has its own recognisable sound.

const RATE := 22050

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.seed = 1337
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_build()


func play(id: String, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	if not _streams.has(id):
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[id]
	p.pitch_scale = pitch
	p.volume_db = volume_db
	p.play()


func get_stream(id: String) -> AudioStream:
	return _streams.get(id)


# --- Synthesis --------------------------------------------------------------
func _build() -> void:
	_streams["hover"] = _make(_tone(1250.0, 0.035, 0.18, "sine"))
	_streams["click"] = _make(_tone(820.0, 0.06, 0.3, "square"))
	_streams["back"] = _make(_sweep(700.0, 420.0, 0.09, 0.3))
	_streams["pause"] = _make(_concat([_tone(660.0, 0.07, 0.3, "sine"), _tone(440.0, 0.1, 0.3, "sine")]))
	_streams["pickup"] = _make(_sweep(700.0, 1500.0, 0.16, 0.35))
	_streams["keycard"] = _make(_concat([_tone(523.0, 0.08, 0.3, "square"), _tone(659.0, 0.08, 0.3, "square"), _tone(784.0, 0.08, 0.3, "square"), _tone(1046.0, 0.22, 0.3, "square")]))
	_streams["medkit"] = _make(_concat([_tone(440.0, 0.1, 0.3, "sine"), _tone(880.0, 0.2, 0.3, "sine")]))
	_streams["denied"] = _make(_concat([_tone(180.0, 0.12, 0.35, "square"), _silence(0.05), _tone(140.0, 0.2, 0.35, "square")]))
	_streams["door"] = _make(_mix(_sweep(220.0, 60.0, 0.7, 0.4), _noise(0.7, 0.25, 0.08)))
	_streams["hurt"] = _make(_mix(_sweep(300.0, 50.0, 0.45, 0.5), _noise(0.45, 0.5, 0.25)))
	_streams["radio"] = _make(_noise(0.22, 0.22, 0.6))
	_streams["step"] = _make(_noise(0.07, 0.35, 0.05))
	_streams["heartbeat"] = _make(_concat([_tone(55.0, 0.11, 0.9, "sine"), _silence(0.08), _tone(48.0, 0.14, 0.7, "sine")]))
	_streams["growl"] = _make(_growl(1.1))
	_streams["win"] = _make(_concat([_tone(392.0, 0.15, 0.3, "square"), _tone(523.0, 0.15, 0.3, "square"), _tone(659.0, 0.15, 0.3, "square"), _tone(784.0, 0.5, 0.3, "square")]))
	_streams["lose"] = _make(_concat([_tone(392.0, 0.25, 0.35, "square"), _tone(330.0, 0.25, 0.35, "square"), _tone(262.0, 0.25, 0.35, "square"), _tone(196.0, 0.7, 0.35, "square")]))
	_streams["transmit"] = _make(_concat([_tone(1200.0, 0.05, 0.2, "sine"), _silence(0.05), _tone(1200.0, 0.05, 0.2, "sine")]))
	_streams["ring"] = _make(_concat([_mix(_tone(440.0, 0.4, 0.22, "sine"), _tone(480.0, 0.4, 0.22, "sine")), _silence(0.2), _mix(_tone(440.0, 0.4, 0.22, "sine"), _tone(480.0, 0.4, 0.22, "sine"))]))
	_streams["crack"] = _make(_mix(_noise(0.14, 0.7, 0.95), _sweep(2600.0, 700.0, 0.06, 0.35)))
	_streams["glass"] = _make(_mix(_noise(0.6, 0.55, 0.97), _pings(1.3, 26)))
	var hum := _make(_hum(2.0))
	hum.loop_mode = AudioStreamWAV.LOOP_FORWARD
	hum.loop_begin = 0
	hum.loop_end = int(2.0 * RATE)
	_streams["hum"] = hum


func _make(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = data
	return s


func _env(i: int, n: int) -> float:
	var attack := minf(1.0, float(i) / (0.004 * RATE))
	return attack * (1.0 - float(i) / float(n))


func _tone(freq: float, dur: float, vol: float, wave: String) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var ph := freq * float(i) / RATE
		var v := sin(TAU * ph)
		if wave == "square":
			v = 1.0 if fmod(ph, 1.0) < 0.5 else -1.0
			v *= 0.6
		s[i] = v * vol * _env(i, n)
	return s


func _sweep(f0: float, f1: float, dur: float, vol: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var ph := 0.0
	for i in n:
		var f := lerpf(f0, f1, float(i) / n)
		ph += f / RATE
		s[i] = sin(TAU * ph) * vol * _env(i, n)
	return s


func _noise(dur: float, vol: float, smooth: float) -> PackedFloat32Array:
	# smooth: 0..1 low-pass amount (higher = brighter)
	var n := int(dur * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var y := 0.0
	for i in n:
		y += smooth * (_rng.randf_range(-1.0, 1.0) - y)
		s[i] = y * vol * _env(i, n) * (1.0 / maxf(smooth, 0.15))
	return s


func _growl(dur: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var ph := 0.0
	var y := 0.0
	for i in n:
		var t := float(i) / RATE
		var f := 62.0 + 18.0 * sin(t * 9.0) - t * 15.0
		ph += f / RATE
		var saw := fmod(ph, 1.0) * 2.0 - 1.0
		y += 0.08 * (_rng.randf_range(-1.0, 1.0) - y)
		var trem := 0.6 + 0.4 * sin(t * 31.0)
		var env := minf(1.0, t * 6.0) * (1.0 - float(i) / n)
		s[i] = (saw * 0.45 + y * 2.0) * trem * env * 0.6
	return s


func _hum(dur: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / RATE
		s[i] = sin(TAU * 55.0 * t) * 0.16 + sin(TAU * 110.0 * t) * 0.06 + sin(TAU * 165.0 * t) * 0.02
	return s


## Many short high "tinkle" pings at random times: falling glass shards.
func _pings(dur: float, count: int) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for c in count:
		var start := int(pow(_rng.randf(), 1.8) * (n - RATE * 0.25))
		var f := _rng.randf_range(2400.0, 6800.0)
		var len_s := int(_rng.randf_range(0.05, 0.22) * RATE)
		var vol := _rng.randf_range(0.05, 0.16)
		for i in len_s:
			if start + i >= n:
				break
			out[start + i] += sin(TAU * f * float(i) / RATE) * vol * exp(-8.0 * float(i) / len_s)
	return out


func _silence(dur: float) -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(int(dur * RATE))
	return s


func _concat(parts: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for p in parts:
		out.append_array(p)
	return out


func _mix(a: PackedFloat32Array, b: PackedFloat32Array) -> PackedFloat32Array:
	var n := maxi(a.size(), b.size())
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var v := 0.0
		if i < a.size():
			v += a[i]
		if i < b.size():
			v += b[i]
		out[i] = v
	return out


func _exit_tree() -> void:
	# Release every stream on quit so no audio playback is left dangling.
	for p in _players:
		p.stop()
		p.stream = null
	_streams.clear()
