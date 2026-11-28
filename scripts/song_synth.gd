class_name SongSynth
extends RefCounted
## Procedural song for Beat Road. Instruments are rendered once, bars are mixed and cached.

const MIX_RATE: int = 22050
const CHORDS: Array = [[57, 60, 64], [53, 57, 60], [48, 52, 55], [55, 59, 62]]
const STEPS: int = 16


static func build_song(bpm: float) -> AudioStreamWAV:
	var bar_samples: int = roundi(Chart.BEATS_PER_BAR * 60.0 / bpm * MIX_RATE)
	var step_samples: int = bar_samples / STEPS
	var rng := RandomNumberGenerator.new()
	rng.seed = 20240607
	var inst: Dictionary = _make_instruments(rng, step_samples)
	var cache: Dictionary = {}
	var bytes := PackedByteArray()
	var bar: int = 0
	for section: Array in Chart.SECTIONS:
		var sec_name: String = section[0]
		for b: int in int(section[1]):
			var chord: int = bar % 4
			var key: String = "%s_%d" % [sec_name, chord]
			if not cache.has(key):
				cache[key] = _encode(_mix_bar(sec_name, chord, bar_samples, step_samples, inst))
			bytes.append_array(cache[key] as PackedByteArray)
			bar += 1
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = bytes
	# Endless: the intro plays once, then everything after it loops forever.
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = Chart.INTRO_BARS * bar_samples
	wav.loop_end = bar * bar_samples
	return wav


static func make_tick() -> AudioStreamWAV:
	var n: int = int(0.04 * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i: int in n:
		var t: float = float(i) / MIX_RATE
		out[i] = sin(TAU * 1800.0 * t) * exp(-t * 90.0) * 0.6
	return _to_wav(out)


static func make_thud() -> AudioStreamWAV:
	var n: int = int(0.2 * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var phase: float = 0.0
	for i: int in n:
		var t: float = float(i) / MIX_RATE
		phase += TAU * (110.0 * exp(-t * 14.0) + 45.0) / MIX_RATE
		out[i] = clampf((sin(phase) * 0.9 + rng.randf_range(-1.0, 1.0) * 0.15 * exp(-t * 60.0)) * exp(-t * 16.0), -1.0, 1.0)
	return _to_wav(out)


static func _to_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	wav.data = _encode(samples)
	return wav


static func _encode(samples: PackedFloat32Array) -> PackedByteArray:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i: int in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	return bytes


static func _make_instruments(rng: RandomNumberGenerator, step_samples: int) -> Dictionary:
	var inst: Dictionary = {}
	inst["kick"] = _kick()
	inst["snare"] = _snare(rng)
	inst["hat"] = _hat(rng)
	for chord: Array in CHORDS:
		var root: int = int(chord[0]) - 24
		if not inst.has("bass%d" % root):
			inst["bass%d" % root] = _tone(_midi_hz(root), step_samples * 2, 0, 14.0)
		for note: int in chord:
			var up: int = note + 12
			if not inst.has("arp%d" % up):
				inst["arp%d" % up] = _tone(_midi_hz(up), step_samples, 1, 18.0)
	return inst


static func _midi_hz(note: int) -> float:
	return 440.0 * pow(2.0, (note - 69) / 12.0)


static func _kick() -> PackedFloat32Array:
	var n: int = int(0.25 * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase: float = 0.0
	for i: int in n:
		var t: float = float(i) / MIX_RATE
		phase += TAU * (50.0 + 110.0 * exp(-t * 30.0)) / MIX_RATE
		out[i] = sin(phase) * exp(-t * 14.0) * 0.95
	return out


static func _snare(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n: int = int(0.18 * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i: int in n:
		var t: float = float(i) / MIX_RATE
		out[i] = (rng.randf_range(-1.0, 1.0) * 0.55 + sin(TAU * 190.0 * t) * 0.4) * exp(-t * 24.0)
	return out


static func _hat(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n: int = int(0.04 * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var prev: float = 0.0
	for i: int in n:
		var t: float = float(i) / MIX_RATE
		var s: float = rng.randf_range(-1.0, 1.0)
		out[i] = (s - prev) * 0.5 * exp(-t * 110.0)
		prev = s
	return out


## wave 0 = saw, 1 = square.
static func _tone(freq: float, n: int, wave: int, decay: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(n)
	for i: int in n:
		var t: float = float(i) / MIX_RATE
		var ph: float = fmod(t * freq, 1.0)
		var w: float = (ph * 2.0 - 1.0) if wave == 0 else (1.0 if ph < 0.5 else -1.0)
		out[i] = w * exp(-t * decay)
	return out


static func _add(mix: PackedFloat32Array, src: PackedFloat32Array, at: int, gain: float) -> void:
	var count: int = mini(src.size(), mix.size() - at)
	for i: int in count:
		mix[at + i] += src[i] * gain


static func _mix_bar(section: String, chord: int, bar_samples: int, step_samples: int, inst: Dictionary) -> PackedFloat32Array:
	var mix := PackedFloat32Array()
	mix.resize(bar_samples)
	var notes: Array = CHORDS[chord]
	var root: int = int(notes[0]) - 24
	for i: int in STEPS:
		var at: int = i * step_samples
		var kick: bool = false
		var snare: bool = false
		var hat: float = 0.0
		var bass: bool = false
		var arp: bool = false
		var eighth: bool = i % 2 == 0
		match section:
			"intro":
				kick = i % 4 == 0
				hat = 0.35 if eighth else 0.0
			"verse":
				kick = i == 0 or i == 8 or i == 10
				snare = i == 4 or i == 12
				hat = 0.3 if eighth else 0.0
				bass = eighth
			"chorus":
				kick = i % 4 == 0
				snare = i == 4 or i == 12
				hat = 0.3 if eighth else 0.0
				bass = eighth
				arp = true
			"break":
				hat = 0.2 if i % 4 == 0 else 0.0
				bass = eighth
			"outro":
				kick = i == 0
		if kick:
			_add(mix, inst["kick"], at, 1.0)
		if snare:
			_add(mix, inst["snare"], at, 0.7)
		if hat > 0.0:
			_add(mix, inst["hat"], at, hat)
		if bass:
			_add(mix, inst["bass%d" % root], at, 0.35)
		if arp:
			_add(mix, inst["arp%d" % (int(notes[i % 3]) + 12)], at, 0.1)
	for i: int in bar_samples:
		mix[i] = clampf(mix[i] * 0.45, -1.0, 1.0)
	return mix
