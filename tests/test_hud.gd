extends SceneTree

const Hud_ = preload("res://scripts/hud.gd")

var _failures: int = 0


func _initialize() -> void:
	await _test_hud()
	print("tests done, failures: ", _failures)
	quit(1 if _failures > 0 else 0)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_failures += 1
		printerr("FAIL: ", msg)


func _test_hud() -> void:
	var h: Hud_ = Hud_.new()
	root.add_child(h)
	_check(h.z_index == 20, "hud z_index 20")
	await process_frame

	h.show_title()
	await process_frame
	await process_frame

	h.show_run()
	h.set_stats(0, 0, 5, 5)
	await process_frame
	h.set_stats(100, 1, 5, 5)
	await process_frame
	h.set_stats(250, 12, 5, 5)
	await process_frame
	h.set_stats(250, 25, 3, 5)   # hp drop of two
	await process_frame
	h.set_stats(250, 0, 3, 5)
	await process_frame
	h.set_stats(250, 0, 4, 5)    # regain
	await process_frame
	h.set_stats(250, 0, 0, 5)    # all lost
	await process_frame
	h.set_stats(0, 0, 3, 0)      # max_hp 0 and changed max
	await process_frame
	h.set_stats(0, 0, 9, 9)
	await create_timer(0.4).timeout

	h.show_result(true, "Victory", PackedStringArray(["Score: 1200", "Max combo: 30"]))
	await create_timer(0.3).timeout
	h.show_result(false, "Defeated", PackedStringArray())
	await process_frame
	h.show_title()
	await process_frame

	_check(Hud_.heart_points(Vector2.ZERO, 30.0).size() >= 3, "heart polygon")
	h.queue_free()
