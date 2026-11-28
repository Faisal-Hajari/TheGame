extends SceneTree

const SongSynth_ = preload("res://scripts/song_synth.gd")
const Conductor_ = preload("res://scripts/conductor.gd")

var _failures: int = 0
var _finished_count: int = 0


func _initialize() -> void:
	_test_synth()
	await _test_conductor()
	await _test_looping_conductor()
	print("tests done, failures: ", _failures)
	quit(1 if _failures > 0 else 0)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_failures += 1
		printerr("FAIL: ", msg)


func _test_synth() -> void:
	var t0: int = Time.get_ticks_msec()
	var wav: AudioStreamWAV = SongSynth_.build_song(120.0)
	var ms: int = Time.get_ticks_msec() - t0
	print("build_song: %d ms" % ms)
	var expected: float = Chart.total_bars() * 4 * 0.5
	_check(absf(wav.get_length() - expected) < 0.01, "length %f vs %f" % [wav.get_length(), expected])
	_check(wav.format == AudioStreamWAV.FORMAT_16_BITS, "format 16-bit")
	_check(wav.mix_rate == SongSynth_.MIX_RATE, "mix rate")
	_check(wav.loop_mode == AudioStreamWAV.LOOP_FORWARD, "song loops forever")
	var bar_samples: int = roundi(4 * 0.5 * SongSynth_.MIX_RATE)
	_check(wav.loop_begin == Chart.INTRO_BARS * bar_samples, "loop starts after the intro")
	_check(wav.loop_end == Chart.total_bars() * bar_samples, "loop ends at the song end")
	var data: PackedByteArray = wav.data
	var peak: int = 0
	var clipped: int = 0
	for i: int in range(0, data.size(), 2):
		var v: int = absi(data.decode_s16(i))
		peak = maxi(peak, v)
		if v >= 32767:
			clipped += 1
	print("peak: %d clipped samples: %d" % [peak, clipped])
	_check(peak > 3000, "song not silent")
	_check(clipped < 20, "too much clipping")
	var tick: AudioStreamWAV = SongSynth_.make_tick()
	var thud: AudioStreamWAV = SongSynth_.make_thud()
	_check(tick.data.size() > 0 and thud.data.size() > 0, "tick/thud non-empty")
	_check(absf(tick.get_length() - 0.04) < 0.01, "tick length")
	_check(absf(thud.get_length() - 0.2) < 0.01, "thud length")


func _on_finished() -> void:
	_finished_count += 1


func _test_looping_conductor() -> void:
	var c: Node = Conductor_.new()
	root.add_child(c)
	await process_frame
	var song: AudioStreamWAV = SongSynth_.build_song(120.0)
	var finished_before: int = _finished_count
	c.finished.connect(_on_finished)
	c.call("play", song)
	_check(is_inf(float(c.get("song_length"))), "looping song has infinite length")
	for i: int in 200:
		c.call("tick", 1.0)   # 200 s, more than three loops
	_check(_finished_count == finished_before, "looping song never finishes")
	_check(absf(float(c.call("song_time")) - 200.0) < 0.01, "clock keeps counting across loops")
	c.call("stop")
	c.queue_free()


func _test_conductor() -> void:
	var stream: AudioStreamWAV = SongSynth_.make_thud()
	var c: Node = Conductor_.new()
	root.add_child(c)
	c.finished.connect(_on_finished)
	await process_frame
	c.call("play", stream)
	_check(c.call("is_playing"), "playing after play")
	var last: float = 0.0
	var mono: bool = true
	var steps: int = int(stream.get_length() / 0.01) - 2
	for i: int in steps:
		c.call("tick", 0.01)
		var t: float = c.call("song_time")
		if t < last:
			mono = false
		last = t
	_check(mono, "song_time monotonic")
	_check(_finished_count == 0, "not finished early")
	c.call("tick", 0.05)
	_check(_finished_count == 1, "finished once after length, got %d" % _finished_count)
	_check(not c.call("is_playing"), "not playing after finish")
	c.call("tick", 1.0)
	_check(_finished_count == 1, "finished not re-emitted")
	_finished_count = 0
	c.call("play", stream)
	c.call("tick", 0.05)
	c.call("stop")
	c.call("tick", 1.0)
	_check(_finished_count == 0 and not c.call("is_playing"), "stop does not emit")
