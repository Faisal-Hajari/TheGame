extends SceneTree

const PathView_ = preload("res://scripts/path_view.gd")

var _failures := 0
var _spawned := 0


func _initialize() -> void:
	await _test_full_run()
	print("tests done, failures: ", _failures)
	quit(1 if _failures > 0 else 0)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_failures += 1
		printerr("FAIL: ", msg)


func _test_full_run() -> void:
	var tuning := BeatTuning.new()
	var state := RunState.new(tuning)
	var view = PathView_.new()
	root.add_child(view)
	await process_frame
	await process_frame  # drawing before reset() must not crash
	view.on_stepped(1)  # handlers before reset() are ignored
	view.reset(state, tuning)
	state.stepped.connect(view.on_stepped)
	state.enemy_moved.connect(view.on_enemy_moved)
	state.engaged.connect(view.on_engaged)
	state.enemy_damaged.connect(view.on_enemy_damaged)
	state.enemy_defeated.connect(view.on_enemy_defeated)
	state.hero_damaged.connect(view.on_hero_damaged)
	state.blocked.connect(view.on_blocked)
	state.enemy_spawned.connect(view.on_enemy_spawned)
	state.enemy_spawned.connect(func(_e: int) -> void: _spawned += 1)
	await process_frame
	view.on_enemy_moved(99, 3)  # bad indices are ignored
	view.on_enemy_damaged(-1, 0)
	for i: int in 4:
		state.resolve(RunState.Kind.TRAVEL, true)
		await process_frame
	var t: float = 0.0
	var guard0: int = 0
	while state.active_enemy < 0 and guard0 < 100:
		guard0 += 1
		t += 0.25
		view.set_song_time(t, 120.0)
		state.on_beat()  # enemy walks up and engages
		await process_frame
	_check(state.active_enemy == 0, "enemy 0 should be engaged, active=%d" % state.active_enemy)
	# An adjacent enemy is drawn at least fight_gap away so the two characters never stack.
	var gap: float = view._enemy_draw_x(0) - view._hero_x
	_check(gap >= view.fight_gap - 0.5, "engaged enemy should keep its distance, gap=%f" % gap)
	state.resolve(RunState.Kind.BLOCK, false)
	await process_frame
	state.resolve(RunState.Kind.BLOCK, true)
	await process_frame
	for i: int in tuning.enemy_hp:
		state.resolve(RunState.Kind.ATTACK, true)
		await process_frame
	_check(not state.is_enemy_alive(0), "enemy 0 should be dead")
	for i: int in 20:
		await process_frame
	# walk the endless road, killing each enemy that engages; new enemies keep spawning
	var guard: int = 0
	while state.step < 120 and guard < 1000:
		guard += 1
		t += 0.1
		view.set_song_time(t, 120.0)
		if state.active_enemy >= 0:
			state.resolve(RunState.Kind.ATTACK, true)
		else:
			state.resolve(RunState.Kind.TRAVEL, true)
		await process_frame
	_check(state.step >= 120, "walked 120 steps, got %d" % state.step)
	_check(_spawned > 3, "enemies spawned during the run: %d" % _spawned)
	_check(view._enemy_x.size() == state.enemy_pos.size(), "view tracks every spawned enemy")
	for i: int in 30:
		await process_frame
	_check(is_instance_valid(view), "view still valid")
	view.reset(RunState.new(tuning), tuning)
	await process_frame
	_check(is_instance_valid(view), "view valid after second reset")
	view.queue_free()
