extends SceneTree

const StageBackground_ = preload("res://scripts/stage_background.gd")

var _failures: int = 0


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_failures += 1
		printerr("FAIL: ", msg)


func _initialize() -> void:
	var bg: Node2D = StageBackground_.new()
	root.add_child(bg)
	await process_frame
	await process_frame  # drawn with no calls (title screen)
	bg.set_song_time(1.23, 120.0)
	bg.set_fight(true)
	bg.flash(Color.WHITE, 1.0)
	for px: float in [0.0, 150.0, 1234.5, 2900.0, 3000.0]:
		bg.set_scroll(px)
		await process_frame
	for i: int in 240:
		bg.set_song_time(i * 0.05, 120.0)
		await process_frame
	_check(bg._fight_t > 0.9, "fight tint should have faded in, got %f" % bg._fight_t)
	_check(bg._flash_t == 0.0, "flash should have decayed, got %f" % bg._flash_t)
	bg.set_fight(false)
	for i: int in 240:
		await process_frame
	_check(bg._fight_t < 0.1, "fight tint should ease out, got %f" % bg._fight_t)
	_check(bg._mid_props.size() > 3 and bg._near_props.size() > 3, "props should be generated")
	print("stage background tests done, failures: ", _failures)
	quit(1 if _failures > 0 else 0)
