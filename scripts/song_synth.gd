class_name SongSynth
extends RefCounted
## Procedural song for Beat Road. Instruments are rendered once, bars are mixed and cached.
## The song is the intro followed by VARIATIONS different renditions of the loop body
## (Chart.SECTIONS after the intro); the WAV loops over all of them, so every loop of the
## song body sounds different. Section layout (and so the note chart) stays the same.
## Pure computation on new objects: safe to call from a WorkerThreadPool task.

const MIX_RATE: int = 22050
const STEPS: int = 16
## How many different loop variations to render before the music cycles.
const VARIATIONS: int = 8

## Chord progressions in A minor (MIDI triads), one chord per bar, cycling every 4 bars.
const PROGRESSIONS: Array = [
	[[57, 60, 64], [53, 57, 60], [48, 52, 55], [55, 59, 62]],   # Am F C G
	[[57, 60, 64], [50, 53, 57], [55, 59, 62], [48, 52, 55]],   # Am Dm G C
	[[57, 60, 64], [55, 59, 62], [53, 57, 60], [52, 56, 59]],   # Am G F E
	[[53, 57, 60], [55, 59, 62], [57, 60, 64], [57, 60, 64]],   # F G Am Am
	[[57, 60, 64], [52, 55, 59], [53, 57, 60], [55, 59, 62]],   # Am Em F G
	[[50, 53, 57], [57, 60, 64], [53, 57, 60], [52, 56, 59]],   # Dm Am F E
]
## Semitone shift per variation (variation 0 is the original key).
const TRANSPOSE: Array = [0, 3, -2, 5, -4, 2, -5, 1]
const VERSE_KICKS: Array = [[0, 8, 10], [0, 6, 8], [0, 3, 8, 11], [0, 8, 11, 14]]
const CHORUS_KICKS: Array = [[0, 4, 8, 12], [0, 4, 8, 10, 12], [0, 3, 6, 8, 12]]
const BASS_RHYTHMS: Array = [
	[0, 2, 4, 6, 8, 10, 12, 14],
	[0, 3, 6, 8, 11, 14],
	[0, 2, 4, 7, 8, 10, 12, 15],
]
## Arp note order over the triad (indices into the chord, 3 = root an octave up).
const ARP_ORDERS: Array = [[0, 1, 2], [2, 1, 0], [0, 1, 2, 1], [0, 2, 1, 3], [0, 3, 1, 2]]
## Minor pentatonic offsets from the chord root, for the lead melody.
const PENTA: Array = [0, 3, 5, 7, 10, 12, 15]


static func build_song(bpm: float, variations: int = VARIATIONS) -> AudioStreamWAV:
	var bar_samples: int = roundi(Chart.BEATS_PER_BAR * 60.0 / bpm * MIX_RATE)
	var step_samples: int = bar_samples / STEPS
	var rng := RandomNumberGenerator.new()
	rng.seed = 20240607
	var inst: Dictionary = _make_drums(rng)
	var bytes := PackedByteArray()
	var intro: Dictionary = make_variation(0)
	var bar: int = 0
	# Intro once, in the original variation.
	for b: int in Chart.INTRO_BARS:
		bytes.append_array(_encode(_mix_bar(String(Chart.SECTIONS[0][0]), bar % 4, b, intro,
				bar_samples, step_samples, inst)))
		bar += 1
	for v: int in maxi(1, variations):
		var spec: Dictionary = make_variation(v)
		var cache: Dictionary = {}
		var loop_bar: int = 0
		for s: int in range(1, Chart.SECTIONS.size()):
			var sec_name: String = Chart.SECTIONS[s][0]
			for b: int in int(Chart.SECTIONS[s][1]):
				var chord: int = bar % 4
				# The lead phrase spans 2 bars, so key the cache on the phrase half too.
				var key: String = "%s_%d_%d" % [sec_name, chord, loop_bar % 2]
				if not cache.has(key):
					cache[key] = _encode(_mix_bar(sec_name, chord, loop_bar, spec,
							bar_samples, step_samples, inst))
				bytes.append_array(cache[key] as PackedByteArray)
				bar += 1
				loop_bar += 1
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = bytes
	# Endless: the intro plays once, then all variations loop forever.
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = Chart.INTRO_BARS * bar_samples
	wav.loop_end = bar * bar_samples
	return wav


## Musical choices for one loop variation, derived from its index (deterministic).
static func make_variation(v: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7919 * (v + 1)
	var spec: Dictionary = {}
	spec["transpose"] = int(TRANSPOSE[v % TRANSPOSE.size()])
	spec["progression"] = PROGRESSIONS[0] if v == 0 else PROGRESSIONS[rng.randi_range(0, PROGRESSIONS.size() - 1)]
	spec["verse_kick"] = VERSE_KICKS[0] if v == 0 else VERSE_KICKS[rng.randi_range(0, VERSE_KICKS.size() - 1)]
	spec["chorus_kick"] = CHORUS_KICKS[0] if v == 0 else CHORUS_KICKS[rng.randi_range(0, CHORUS_KICKS.size() - 1)]
	spec["bass_rhythm"] = BASS_RHYTHMS[0] if v == 0 else BASS_RHYTHMS[rng.randi_range(0, BASS_RHYTHMS.size() - 1)]
	spec["bass_octave_hop"] = v != 0 and rng.randf() < 0.5
	spec["arp_order"] = ARP_ORDERS[0] if v == 0 else ARP_ORDERS[rng.randi_range(0, ARP_ORDERS.size() - 1)]
	spec["arp_wave"] = 1 if v == 0 else rng.randi_range(0, 1)
	spec["arp_octave"] = 12 if v == 0 else [12, 24][rng.randi_range(0, 1)]
	spec["hat_16ths"] = v != 0 and rng.randf() < 0.4
	spec["ghost_snare"] = v != 0 and rng.randf() < 0.5
	spec["lead_in_verse"] = v != 0 and rng.randf() < 0.35
	# Lead melody: a 2-bar phrase on 8ths; -1 = rest, otherwise an index into PENTA.
	var phrase: Array[int] = []
	var degree: int = rng.randi_range(0, 3)
	for i: int in 16:
		if rng.randf() < 0.3 or (v == 0 and i % 4 == 3):
			phrase.append(-1)
		else:
			degree = clampi(degree + rng.randi_range(-2, 2), 0, PENTA.size() - 1)
			phrase.append(degree)
	spec["lead"] = phrase
	return spec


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


static func _make_drums(rng: RandomNumberGenerator) -> Dictionary:
	var inst: Dictionary = {}
	inst["kick"] = _kick()
	inst["snare"] = _snare(rng)
	inst["hat"] = _hat(rng)
	return inst


## Pitched one-shots are rendered on first use and cached in `inst`.
## kind: "bass" (saw, 2 steps), "arp0"/"arp1" (saw/square, 1 step), "lead" (soft triangle, 2 steps).
static func _pitched(inst: Dictionary, kind: String, note: int, step_samples: int) -> PackedFloat32Array:
	var key: String = "%s_%d" % [kind, note]
	if not inst.has(key):
		var hz: float = _midi_hz(note)
		match kind:
			"bass":
				inst[key] = _tone(hz, step_samples * 2, 0, 14.0)
			"arp0":
				inst[key] = _tone(hz, step_samples, 0, 20.0)
			"arp1":
				inst[key] = _tone(hz, step_samples, 1, 18.0)
			_:
				inst[key] = _tone(hz, step_samples * 2, 2, 7.0)
	return inst[key]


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


## wave 0 = saw, 1 = square, 2 = triangle (soft, with a short attack).
static func _tone(freq: float, n: int, wave: int, decay: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(n)
	for i: int in n:
		var t: float = float(i) / MIX_RATE
		var ph: float = fmod(t * freq, 1.0)
		var w: float
		match wave:
			0:
				w = ph * 2.0 - 1.0
			1:
				w = 1.0 if ph < 0.5 else -1.0
			_:
				w = (4.0 * absf(ph - 0.5) - 1.0) * minf(t / 0.01, 1.0)
		out[i] = w * exp(-t * decay)
	return out


static func _add(mix: PackedFloat32Array, src: PackedFloat32Array, at: int, gain: float) -> void:
	var count: int = mini(src.size(), mix.size() - at)
	for i: int in count:
		mix[at + i] += src[i] * gain


## Mixes one bar. loop_bar = bar index inside the loop body (selects the lead phrase half).
static func _mix_bar(section: String, chord: int, loop_bar: int, spec: Dictionary,
		bar_samples: int, step_samples: int, inst: Dictionary) -> PackedFloat32Array:
	var mix := PackedFloat32Array()
	mix.resize(bar_samples)
	var tr: int = spec["transpose"]
	var notes: Array = (spec["progression"] as Array)[chord]
	var root: int = int(notes[0]) - 24 + tr
	var bass_hits: Array = spec["bass_rhythm"]
	var arp_order: Array = spec["arp_order"]
	var arp_kind: String = "arp%d" % int(spec["arp_wave"])
	var lead: Array = spec["lead"]
	var hat_16: bool = spec["hat_16ths"]
	for i: int in STEPS:
		var at: int = i * step_samples
		var kick: bool = false
		var snare: float = 0.0
		var hat: float = 0.0
		var bass: bool = false
		var arp: bool = false
		var lead_on: bool = false
		var eighth: bool = i % 2 == 0
		var hat_hit: float = (0.3 if eighth else 0.14) if hat_16 else (0.3 if eighth else 0.0)
		match section:
			"intro":
				kick = i % 4 == 0
				hat = 0.35 if eighth else 0.0
			"verse":
				kick = (spec["verse_kick"] as Array).has(i)
				snare = 0.7 if (i == 4 or i == 12) else (0.22 if spec["ghost_snare"] and i == 14 else 0.0)
				hat = hat_hit
				bass = bass_hits.has(i)
				lead_on = spec["lead_in_verse"] and eighth
			"chorus":
				kick = (spec["chorus_kick"] as Array).has(i)
				snare = 0.7 if (i == 4 or i == 12) else (0.22 if spec["ghost_snare"] and i == 14 else 0.0)
				hat = hat_hit
				bass = bass_hits.has(i)
				arp = true
				lead_on = eighth
			"break":
				hat = 0.2 if i % 4 == 0 else 0.0
				bass = bass_hits.has(i)
			"outro":
				kick = i == 0
		if kick:
			_add(mix, inst["kick"], at, 1.0)
		if snare > 0.0:
			_add(mix, inst["snare"], at, snare)
		if hat > 0.0:
			_add(mix, inst["hat"], at, hat)
		if bass:
			var bn: int = root + (12 if spec["bass_octave_hop"] and i % 4 == 2 else 0)
			_add(mix, _pitched(inst, "bass", bn, step_samples), at, 0.35)
		if arp:
			var idx: int = int(arp_order[i % arp_order.size()])
			var an: int = (int(notes[0]) + 12 if idx == 3 else int(notes[idx])) + tr + int(spec["arp_octave"])
			_add(mix, _pitched(inst, arp_kind, an, step_samples), at, 0.09)
		if lead_on:
			var degree: int = int(lead[(loop_bar % 2) * 8 + i / 2])
			if degree >= 0:
				var ln: int = int(notes[0]) + tr + 12 + int(PENTA[degree])
				_add(mix, _pitched(inst, "lead", ln, step_samples), at, 0.16)
	for i: int in bar_samples:
		mix[i] = clampf(mix[i] * 0.45, -1.0, 1.0)
	return mix
