extends SceneTree
## End-to-end on the real main scene (endless mode):
## - autoplay survives a long run, keeps walking and defeating enemies, never misses;
## - with no input, the first enemy walks up and defeats the hero.
## The song clock runs 10x via Engine.time_scale (the headless conductor follows delta).

const TIME_SCALE: float = 10.0
## Song seconds autoplay must survive (several loops of the 56 s song body).
const AUTOPLAY_SONG_SECONDS: float = 200.0
const MAX_REAL_SECONDS: float = 60.0

var _failures: int = 0


func _initialize() -> void:
	Engine.time_scale = TIME_SCALE
	await _test_autoplay_survives()
	await _test_idle_is_defeated()
	print("test_autoplay done, failures: ", _failures)
	quit(1 if _failures > 0 else 0)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_failures += 1
		printerr("FAIL: ", msg)


func _make_main(autoplay: bool) -> Node:
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	main.set("autoplay", autoplay)
	root.add_child(main)
	await process_frame
	return main


func _test_autoplay_survives() -> void:
	var main: Node = await _make_main(true)
	var started: int = Time.get_ticks_msec()
	while main.get("_phase") == 0 and Time.get_ticks_msec() - started < 10000:
		await process_frame   # the song renders on a worker thread first
	_check(main.get("_phase") == 1, "autoplay started once the song was ready")
	var pairs_seen: int = 0
	while float(main.get("_now")) < AUTOPLAY_SONG_SECONDS and main.get("_phase") == 1 \
			and Time.get_ticks_msec() - started < MAX_REAL_SECONDS * 1000.0:
		pairs_seen = maxi(pairs_seen, (main.get("_partners") as Dictionary).size())
		await process_frame
	var state: RunState = main.get("_state")
	print("autoplay: t=%.0f s step=%d enemies=%d score=%d hp=%d" % [
			main.get("_now"), state.step, state.enemies_defeated, main.get("_score"), state.hero_hp])
	_check(float(main.get("_now")) >= AUTOPLAY_SONG_SECONDS, "ran %.0f song seconds" % main.get("_now"))
	_check(main.get("_phase") == 1 and not state.finished, "autoplay still alive")
	_check(state.hero_hp == state._tuning.hero_max_hp, "autoplay never took a hit (hp %d)" % state.hero_hp)
	_check(int(main.get("_misses")) == 0, "autoplay never misses")
	_check(state.enemies_defeated >= 5, "defeated several enemies, got %d" % state.enemies_defeated)
	_check(state.step >= 60, "kept walking the endless road, step %d" % state.step)
	_check(pairs_seen > 0, "choice pairs appeared")
	main.queue_free()
	await process_frame


func _test_idle_is_defeated() -> void:
	var main: Node = await _make_main(false)
	main.call("_start_run")
	var started: int = Time.get_ticks_msec()
	while main.get("_phase") != 2 and Time.get_ticks_msec() - started < MAX_REAL_SECONDS * 1000.0:
		await process_frame
	var state: RunState = main.get("_state")
	_check(main.get("_phase") == 2, "idle run reaches the result screen")
	_check(state.finished and state.hero_hp <= 0, "idle hero defeated, hp %d" % state.hero_hp)
	_check(state.step == 0 and state.enemy_pos[0] == 1, "the first enemy walked all the way to the hero")
	_check(int(main.get("_misses")) > 0, "idle misses counted")
	main.queue_free()
	await process_frame
