class_name Chart
extends RefCounted
## Song layout and note chart. SECTIONS drives both the synthesized music and the notes.

## [section name, bars, beats between notes (0 = no notes)]. Section names:
## "intro", "verse", "chorus", "break", "outro".
const SECTIONS: Array = [
	["intro", 2, 0],
	["verse", 8, 2],
	["chorus", 8, 1],
	["break", 4, 2],
	["chorus", 8, 1],
	["outro", 2, 0],
]
const BEATS_PER_BAR: int = 4


static func total_bars() -> int:
	var bars: int = 0
	for section: Array in SECTIONS:
		bars += int(section[1])
	return bars


## Hit times in seconds, ascending.
static func note_times(bpm: float) -> PackedFloat64Array:
	var beat_len: float = 60.0 / bpm
	var times := PackedFloat64Array()
	var bar: int = 0
	for section: Array in SECTIONS:
		var bars: int = section[1]
		var every: int = section[2]
		if every > 0:
			for b: int in bars * BEATS_PER_BAR:
				if b % every == 0:
					times.append((bar * BEATS_PER_BAR + b) * beat_len)
		bar += bars
	return times


## Screen positions that wander smoothly around `area`, each at least `min_gap`
## from the previous two so consecutive targets never overlap.
static func note_positions(count: int, area: Rect2, min_gap: float, rng_seed: int) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var out := PackedVector2Array()
	var pos: Vector2 = area.get_center()
	var angle: float = rng.randf() * TAU
	for i: int in count:
		var candidate: Vector2 = pos
		for attempt: int in 20:
			angle += rng.randf_range(-1.1, 1.1)
			candidate = pos + Vector2.from_angle(angle) * rng.randf_range(min_gap, min_gap * 1.5)
			if not area.has_point(candidate):
				angle = (area.get_center() - pos).angle() + rng.randf_range(-0.6, 0.6)
				continue
			if out.size() >= 2 and candidate.distance_to(out[out.size() - 2]) < min_gap:
				continue
			break
		candidate = candidate.clamp(area.position, area.end)
		out.append(candidate)
		pos = candidate
	return out
