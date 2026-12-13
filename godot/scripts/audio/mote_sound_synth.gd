class_name MoteSoundSynth
extends Node
## Self-contained procedural AudioStreamWAV synthesizer for Mote's slime foley, stealth cues,
## combat impacts, metal remnant clinks, valve cranks, and sunlit emergence fanfare.
## Requires zero external .wav/.ogg files!

const SAMPLE_RATE: int = 22050

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0


func _ready() -> void:
	for i in range(8):
		var p := AudioStreamPlayer.new()
		p.volume_db = -7.0
		add_child(p)
		_players.append(p)
	_build_all_sounds()


func play(sfx_name: String, pitch_jitter: float = 0.08, vol_db: float = -7.0) -> void:
	if not _streams.has(sfx_name) or _players.is_empty():
		return
	var p: AudioStreamPlayer = _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	p.stream = _streams[sfx_name]
	p.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	p.volume_db = vol_db
	p.play()


func _build_all_sounds() -> void:
	_streams["morph"] = _synth_sweep(0.18, 220.0, 420.0, 0.25, true)
	_streams["hop"] = _synth_sweep(0.12, 185.0, 365.0, 0.035, true)
	_streams["splash"] = _synth_sweep(0.32, 245.0, 62.0, 0.32, true)
	_streams["rigid"] = _synth_chord(0.24, [520.0, 780.0, 1170.0], 0.08)
	_streams["wall_stick"] = _synth_sweep(0.14, 340.0, 140.0, 0.35, true)
	_streams["slingshot"] = _synth_sweep(0.26, 150.0, 680.0, 0.18, false)
	_streams["tentacle"] = _synth_sweep(0.20, 480.0, 180.0, 0.42, true)
	_streams["stun"] = _synth_sweep(0.22, 260.0, 82.0, 0.50, false)
	_streams["ambush"] = _synth_chord(0.30, [330.0, 495.0, 660.0], 0.12)
	_streams["damage"] = _synth_sweep(0.28, 190.0, 58.0, 0.65, true)
	_streams["absorb"] = _synth_sweep(0.16, 280.0, 620.0, 0.12, false)
	_streams["clink"] = _synth_chord(0.18, [1680.0, 2410.0, 3190.0], 0.15)
	_streams["switch"] = _synth_chord(0.26, [240.0, 360.0, 480.0], 0.10)
	_streams["shatter"] = _synth_sweep(0.32, 320.0, 70.0, 0.85, false)
	_streams["alert"] = _synth_sweep(0.22, 420.0, 740.0, 0.06, false)
	_streams["victory"] = _synth_chord(0.95, [261.6, 329.6, 392.0, 523.25], 0.04)


func _synth_sweep(duration: float, f0: float, f1: float, noise_mix: float, squishy: bool) -> AudioStreamWAV:
	var n: int = int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var env: float = sin(minf(1.0, t * 8.0) * PI * 0.5) * pow(1.0 - t, 1.45)
		var freq: float = lerpf(f0, f1, t)
		if squishy:
			freq += sin(t * TAU * 7.5) * (absf(f1 - f0) * 0.18)
		phase += TAU * freq / float(SAMPLE_RATE)
		var tone: float = sin(phase)
		var nz: float = randf_range(-1.0, 1.0)
		var s: float = (tone * (1.0 - noise_mix) + nz * noise_mix) * env * 0.72
		var iv: int = clampi(int(s * 32767.0), -32767, 32767)
		data[i * 2] = iv & 0xFF
		data[i * 2 + 1] = (iv >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	return wav


func _synth_chord(duration: float, freqs: Array[float], noise_mix: float) -> AudioStreamWAV:
	var n: int = int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var inv_c: float = 1.0 / maxf(1.0, float(freqs.size()))
	for i in range(n):
		var t: float = float(i) / float(n)
		var env: float = sin(minf(1.0, t * 14.0) * PI * 0.5) * pow(1.0 - t, 1.65)
		var acc: float = 0.0
		for f in freqs:
			acc += sin(TAU * f * (float(i) / float(SAMPLE_RATE)))
		acc *= inv_c
		var nz: float = randf_range(-1.0, 1.0)
		var s: float = (acc * (1.0 - noise_mix) + nz * noise_mix) * env * 0.75
		var iv: int = clampi(int(s * 32767.0), -32767, 32767)
		data[i * 2] = iv & 0xFF
		data[i * 2 + 1] = (iv >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	return wav
