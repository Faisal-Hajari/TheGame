extends SceneTree
## Rules tests for RunState and Chart. Run: godot_console --headless --path . -s tests/test_rules.gd

var _failures: int = 0


func _initialize() -> void:
	_test_travel_steps_and_engages_enemy()
	_test_attack_defeats_enemy_and_resumes_travel()
	_test_block_miss_hurts_and_can_lose()
	_test_misses_that_dont_matter()
	_test_reaching_flag_wins()
	_test_time_up_loses_once()
	_test_enemy_approaches_on_beats()
	_test_enemies_freeze_during_fight_and_dont_stack()
	_test_choice_outcomes()
	_test_chart()
	print("test_rules done, failures: ", _failures)
	quit(1 if _failures > 0 else 0)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_failures += 1
		printerr("FAIL: ", msg)


func _tuning() -> BeatTuning:
	var t := BeatTuning.new()
	t.path_length = 8
	t.enemy_steps = PackedInt32Array([4])
	t.enemy_hp = 2
	t.hero_max_hp = 2
	t.enemy_pattern = PackedStringArray(["attack", "block", "choice"])
	t.aggro_range = 3
	t.enemy_walk_beats = 2
	return t


func _walk(state: RunState, steps: int) -> void:
	for i: int in steps:
		state.resolve(RunState.Kind.TRAVEL, true)


func _test_travel_steps_and_engages_enemy() -> void:
	var state := RunState.new(_tuning())
	var engaged: Array[int] = []
	state.engaged.connect(func(e: int) -> void: engaged.append(e))
	_check(state.next_kinds() == [RunState.Kind.TRAVEL], "travel notes before any enemy")
	_walk(state, 3)
	_check(state.step == 3, "3 travel hits = step 3, got %d" % state.step)
	_check(engaged == [0], "engages enemy one step before it, got %s" % str(engaged))
	_walk(state, 2)
	_check(state.step == 3, "travel is blocked while engaged, got %d" % state.step)
	_check(state.next_kinds() == [RunState.Kind.ATTACK], "pattern starts with attack")
	_check(state.next_kinds() == [RunState.Kind.BLOCK], "pattern then block")
	_check(state.next_kinds() == [RunState.Kind.ATTACK, RunState.Kind.BLOCK], "choice gives attack + block")
	_check(state.next_kinds() == [RunState.Kind.ATTACK], "pattern repeats")


func _test_attack_defeats_enemy_and_resumes_travel() -> void:
	var state := RunState.new(_tuning())
	var defeated: Array[int] = []
	state.enemy_defeated.connect(func(e: int) -> void: defeated.append(e))
	_walk(state, 3)
	state.resolve(RunState.Kind.ATTACK, true)
	_check(state.enemy_hp[0] == 1, "attack hit removes 1 enemy hp")
	state.resolve(RunState.Kind.ATTACK, true)
	_check(defeated == [0] and state.active_enemy == -1, "enemy defeated at 0 hp")
	_check(state.next_kinds() == [RunState.Kind.TRAVEL], "travel notes resume")
	_walk(state, 1)
	_check(state.step == 4, "hero walks onto the defeated enemy's step")


func _test_block_miss_hurts_and_can_lose() -> void:
	var state := RunState.new(_tuning())
	var reasons: Array[String] = []
	state.lost.connect(func(r: String) -> void: reasons.append(r))
	_walk(state, 3)
	state.resolve(RunState.Kind.BLOCK, true)
	_check(state.hero_hp == 2, "blocked hit costs nothing")
	state.resolve(RunState.Kind.BLOCK, false)
	_check(state.hero_hp == 1, "missed block costs 1 hp")
	state.resolve(RunState.Kind.BLOCK, false)
	_check(state.finished and reasons == ["Defeated"], "0 hp loses with Defeated")
	state.resolve(RunState.Kind.BLOCK, false)
	_check(state.hero_hp == 0, "no damage after the run ended")


func _test_misses_that_dont_matter() -> void:
	var state := RunState.new(_tuning())
	state.resolve(RunState.Kind.TRAVEL, false)
	_check(state.step == 0, "missed travel doesn't move")
	state.resolve(RunState.Kind.BLOCK, false)
	_check(state.hero_hp == 2, "block note without an enemy can't hurt")
	_walk(state, 3)
	state.resolve(RunState.Kind.ATTACK, false)
	_check(state.enemy_hp[0] == 2 and state.hero_hp == 2, "missed attack changes nothing")


func _test_reaching_flag_wins() -> void:
	var state := RunState.new(_tuning())
	var wins: Array[int] = [0]
	state.won.connect(func() -> void: wins[0] += 1)
	_walk(state, 3)
	state.resolve(RunState.Kind.ATTACK, true)
	state.resolve(RunState.Kind.ATTACK, true)
	_walk(state, 10)
	_check(state.step == 8 and state.finished and wins[0] == 1, "win once at path end, step=%d" % state.step)


func _test_time_up_loses_once() -> void:
	var state := RunState.new(_tuning())
	var reasons: Array[String] = []
	state.lost.connect(func(r: String) -> void: reasons.append(r))
	state.time_up()
	state.time_up()
	_check(reasons == ["Out of time"], "time_up loses exactly once, got %s" % str(reasons))


func _beats(state: RunState, n: int) -> void:
	for i: int in n:
		state.on_beat()


func _test_enemy_approaches_on_beats() -> void:
	var state := RunState.new(_tuning())   # enemy at 4, aggro 3, walks every 2 beats
	var moves: Array[int] = []
	var engaged: Array[int] = []
	state.enemy_moved.connect(func(_e: int, p: int) -> void: moves.append(p))
	state.engaged.connect(func(e: int) -> void: engaged.append(e))
	_check(not state.is_enemy_approaching(0), "enemy 4 steps away is outside aggro 3")
	_beats(state, 4)
	_check(moves.is_empty(), "no movement out of range, got %s" % str(moves))
	_walk(state, 1)   # hero 1, enemy 4 -> 3 away
	_check(state.is_enemy_approaching(0), "enemy now in range")
	_beats(state, 1)
	_check(moves.is_empty(), "moves only every 2nd beat")
	_beats(state, 1)
	_check(moves == [3], "enemy steps to 3, got %s" % str(moves))
	_check(engaged == [], "not adjacent yet")
	_beats(state, 2)
	_check(moves == [3, 2] and engaged == [0], "enemy walks up to hero and engages, moves=%s" % str(moves))
	_walk(state, 3)
	_check(state.step == 1, "hero can't walk through an engaged enemy")


func _test_enemies_freeze_during_fight_and_dont_stack() -> void:
	var t := _tuning()
	t.enemy_steps = PackedInt32Array([3, 4])
	t.aggro_range = 5
	var state := RunState.new(t)
	_walk(state, 1)   # hero 1, enemy0 at 3, enemy1 at 4
	_beats(state, 2)  # enemy0 -> 2 (adjacent, engages); enemy1 can't enter 3? it can, 3 is now free
	_check(state.active_enemy == 0, "nearest enemy engages")
	var before: Array[int] = state.enemy_pos.duplicate()
	_beats(state, 6)
	_check(state.enemy_pos == before, "everyone freezes during a fight")
	for i: int in state.enemy_pos.size():
		for j: int in range(i + 1, state.enemy_pos.size()):
			_check(state.enemy_pos[i] != state.enemy_pos[j], "two enemies never share a step")


func _test_choice_outcomes() -> void:
	# Pick attack: enemy -1, and the unpicked block hurts.
	var state := RunState.new(_tuning())
	_walk(state, 3)
	state.resolve(RunState.Kind.ATTACK, true)
	state.resolve(RunState.Kind.BLOCK, false)
	_check(state.enemy_hp[0] == 1 and state.hero_hp == 1, "attack pick trades a hit")
	# Pick block: nothing changes.
	state = RunState.new(_tuning())
	_walk(state, 3)
	state.resolve(RunState.Kind.ATTACK, false)
	state.resolve(RunState.Kind.BLOCK, true)
	_check(state.enemy_hp[0] == 2 and state.hero_hp == 2, "block pick is safe")
	# Both: damage without taking a hit.
	state = RunState.new(_tuning())
	_walk(state, 3)
	state.resolve(RunState.Kind.ATTACK, true)
	state.resolve(RunState.Kind.BLOCK, true)
	_check(state.enemy_hp[0] == 1 and state.hero_hp == 2, "hitting both is best")


func _test_chart() -> void:
	var times: PackedFloat64Array = Chart.note_times(120.0)
	_check(times.size() == 88, "88 notes at 120 BPM, got %d" % times.size())
	_check(is_equal_approx(times[0], 4.0), "first note after 2-bar intro (4 s), got %f" % times[0])
	for i: int in range(1, times.size()):
		if times[i] <= times[i - 1]:
			_check(false, "times ascending at %d" % i)
			break
	_check(times[times.size() - 1] < Chart.total_bars() * 2.0, "last note before song end")
	var area := Rect2(130, 110, 1020, 350)
	var positions: PackedVector2Array = Chart.note_positions(times.size(), area, 114.0, 7)
	_check(positions.size() == times.size(), "one position per note")
	var grown: Rect2 = area.grow(0.5)
	for i: int in positions.size():
		if not grown.has_point(positions[i]):
			_check(false, "position %d inside stage area: %s" % [i, str(positions[i])])
			break
	for i: int in range(1, positions.size()):
		if positions[i].distance_to(positions[i - 1]) < 60.0:
			_check(false, "consecutive targets overlap at %d" % i)
			break
