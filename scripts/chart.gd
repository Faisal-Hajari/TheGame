class_name Chart
extends RefCounted
## Endless note chart. SECTIONS drives both the synthesized music and the notes:
## the intro plays once, then the remaining sections loop forever.
## Create one per run and pull notes with next_note().

## [section name, bars, beats between notes (0 = no notes)]. Section names:
## "intro", "verse", "chorus", "break" (song_synth.gd knows how each sounds).
const SECTIONS: Array = [
	["intro", 2, 0],
	["verse", 8, 2],
	["chorus", 8, 1],
	["break", 4, 2],
	["chorus", 8, 1],
]
const BEATS_PER_BAR: int = 4
## Bars before the loop starts (the first SECTIONS entry).
const INTRO_BARS: int = 2

var _bpm: float
var _area: Rect2
var _min_gap: float
var _rng := RandomNumberGenerator.new()
var _angle: float
var _pos: Vector2
var _prev: Vector2
var _has_prev: bool = false
var _bar: int = 0
var _queue: Array[float] = []


func _init(bpm: float, area: Rect2, min_gap: float, rng_seed: int) -> void:
	_bpm = bpm
	_area = area
	_min_gap = min_gap
	_rng.seed = rng_seed
	_angle = _rng.randf() * TAU
	_pos = area.get_center()


## Bars in the rendered song (intro + one loop).
static func total_bars() -> int:
	var bars: int = 0
	for section: Array in SECTIONS:
		bars += int(section[1])
	return bars


## Bars in one loop of the song body.
static func loop_bars() -> int:
	return total_bars() - INTRO_BARS


## The SECTIONS entry playing in `bar` (bars past the end wrap into the loop).
static func section_for_bar(bar: int) -> Array:
	var b: int = bar
	if b >= INTRO_BARS:
		b = INTRO_BARS + (b - INTRO_BARS) % loop_bars()
	for section: Array in SECTIONS:
		if b < int(section[1]):
			return section
		b -= int(section[1])
	return SECTIONS[SECTIONS.size() - 1]


## Hit times (seconds) of the notes in one bar, ascending.
static func bar_note_times(bar: int, bpm: float) -> Array[float]:
	var times: Array[float] = []
	var every: int = section_for_bar(bar)[2]
	if every <= 0:
		return times
	var beat_len: float = 60.0 / bpm
	for b: int in BEATS_PER_BAR:
		if b % every == 0:
			times.append((bar * BEATS_PER_BAR + b) * beat_len)
	return times


## Next note forever: {"time": float, "pos": Vector2}. Positions wander smoothly
## around the area and never land within min_gap of the previous two notes.
func next_note() -> Dictionary:
	while _queue.is_empty():
		_queue = bar_note_times(_bar, _bpm)
		_bar += 1
	var time: float = _queue.pop_front()
	return {"time": time, "pos": _next_position()}


func _next_position() -> Vector2:
	var candidate: Vector2 = _pos
	for attempt: int in 20:
		_angle += _rng.randf_range(-1.1, 1.1)
		candidate = _pos + Vector2.from_angle(_angle) * _rng.randf_range(_min_gap, _min_gap * 1.5)
		if not _area.has_point(candidate):
			_angle = (_area.get_center() - _pos).angle() + _rng.randf_range(-0.6, 0.6)
			continue
		if _has_prev and candidate.distance_to(_prev) < _min_gap:
			continue
		break
	candidate = candidate.clamp(_area.position, _area.end)
	_prev = _pos
	_has_prev = true
	_pos = candidate
	return candidate
