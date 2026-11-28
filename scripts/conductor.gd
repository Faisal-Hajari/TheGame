class_name Conductor
extends Node
## Plays the song and exposes a monotonic song clock. A looping stream
## (AudioStreamWAV with a loop region) plays forever and the clock keeps
## counting across loops; song_length is INF for those.

signal finished

var song_length: float = 0.0

var _player: AudioStreamPlayer
var _playing: bool = false
var _dummy_clock: float = 0.0
var _last_time: float = 0.0
## Loop region of the current stream in seconds (0 length = no loop).
var _loop_begin: float = 0.0
var _loop_len: float = 0.0
var _loops: int = 0
var _last_raw: float = 0.0


func _ready() -> void:
	_ensure_player()


func play(stream: AudioStream) -> void:
	_ensure_player()
	song_length = stream.get_length()
	_loop_begin = 0.0
	_loop_len = 0.0
	var wav := stream as AudioStreamWAV
	if wav != null and wav.loop_mode != AudioStreamWAV.LOOP_DISABLED and wav.loop_end > wav.loop_begin:
		_loop_begin = float(wav.loop_begin) / wav.mix_rate
		_loop_len = float(wav.loop_end - wav.loop_begin) / wav.mix_rate
		song_length = INF
	_loops = 0
	_last_raw = 0.0
	_dummy_clock = 0.0
	_last_time = 0.0
	_playing = true
	_player.stream = stream
	if _player.is_inside_tree():
		_player.play()


func stop() -> void:
	_playing = false
	if _player != null:
		_player.stop()


func is_playing() -> bool:
	return _playing


func tick(delta: float) -> void:
	if not _playing:
		return
	_dummy_clock += delta
	if song_time() >= song_length:
		_finish()


func song_time() -> float:
	var t: float = _last_time
	if _playing:
		if _is_dummy():
			t = _dummy_clock
		elif _player.playing:
			var raw: float = _player.get_playback_position()
			# The playback position jumps back to the loop start each time the loop wraps.
			if _loop_len > 0.0 and raw + _loop_len * 0.5 < _last_raw:
				_loops += 1
			_last_raw = raw
			t = raw + _loops * _loop_len + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
	_last_time = maxf(_last_time, maxf(t, 0.0))
	return _last_time


func _ensure_player() -> void:
	if _player != null:
		return
	_player = AudioStreamPlayer.new()
	add_child(_player)
	_player.finished.connect(_on_player_finished)


func _is_dummy() -> bool:
	return AudioServer.get_driver_name() == "Dummy"


func _on_player_finished() -> void:
	if _playing and not _is_dummy():
		_finish()


func _finish() -> void:
	if not _playing:
		return
	_playing = false
	finished.emit()
