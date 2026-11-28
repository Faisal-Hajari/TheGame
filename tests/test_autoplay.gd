extends SceneTree
## End-to-end: the real main scene with autoplay must clear the road before the
## song ends; with no input it must lose by running out of time.
## Runs the song at 10x via Engine.time_scale (the conductor's headless clock follows delta).

const TIME_SCALE: float = 10.0
const MAX_SECONDS: float = 30.0

var _failures: int = 0


func _initialize() -> void:
	Engine.time_scale = TIME_SCALE
	await _test_autoplay_clears()
	await _test_idle_runs_out_of_time()
	print("test_autoplay done, failures: ", _failures)
	quit(1 if _failures > 0 else 0)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_failures += 1
		printerr("FAIL: ", msg)


func _run_main(autoplay: bool, start: bool) -> Node:
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	main.set("autoplay", autoplay)
	root.add_child(main)
	await process_frame
	if start:
		main.call("_start_run")
	var started: int = Time.get_ticks_msec()
	while main.get("_phase") != 2 and Time.get_ticks_msec() - started < MAX_SECONDS * 1000.0:
		await process_frame
	return main


func _test_autoplay_clears() -> void:
	var main: Node = await _run_main(true, false)
	var state: RunState = main.get("_state")
	_check(main.get("_phase") == 2, "autoplay reached the result screen")
	_check(main.get("_result_title") == "Cleared!", "autoplay clears, got '%s'" % main.get("_result_title"))
	_check(state != null and state.step == state._tuning.path_length, "hero at the flag")
	_check(int(main.get("_misses")) == 0, "autoplay never misses")
	for i: int in state.enemy_hp.size():
		_check(state.enemy_hp[i] == 0, "enemy %d defeated" % i)
	print("autoplay: score=%d perfect=%d step=%d" % [main.get("_score"), main.get("_perfects"), state.step])
	main.queue_free()
	await process_frame


func _test_idle_runs_out_of_time() -> void:
	var main: Node = await _run_main(false, true)
	var state: RunState = main.get("_state")
	_check(main.get("_result_title") == "Out of time", "idle run ends out of time, got '%s'" % main.get("_result_title"))
	_check(state.step == 0 and state.hero_hp == state._tuning.hero_max_hp, "idle hero never moved or got hurt")
	_check(int(main.get("_misses")) == 88, "every note missed, got %d" % main.get("_misses"))
	main.queue_free()
	await process_frame
