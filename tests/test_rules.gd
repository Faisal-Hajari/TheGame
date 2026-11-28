extends SceneTree
## Rules tests for RunState (endless) and Chart. Run: godot_console --headless --path . -s tests/test_rules.gd

var _failures: int = 0


func _initialize() -> void:
	_test_travel_steps_and_engages_enemy()
	_test_attack_defeats_enemy_heals_and_resumes_travel()
	_test_block_miss_hurts_and_can_lose()
	_test_misses_that_dont_matter()
	_test_enemy_approaches_on_beats()
	_test_enemies_freeze_during_fight_and_dont_stack()
	_test_choice_outcomes()
	_test_endless_spawning()
	_test_chart()
	print("test_rules done, failures: ", _failures)
	quit(1 if _failures > 0 else 0)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_failures += 1
		printerr("FAIL: ", msg)


## One enemy close by (step 4), the next far away, 2 HP each, hero 3 HP.
func _tuning() -> BeatTuning:
	var t := BeatTuning.new()
	t.first_enemy_step = 4
	t.enemy_gap_min = 30
	t.enemy_gap_max = 30
	t.spawn_ahead = 10
	t.enemy_hp = 2
	t.enemy_hp_growth_every = 100
	t.hero_max_hp = 3
	t.heal_on_kill = 1
	t.enemy_pattern = PackedStringArray(["attack", "block", "choice"])
	t.aggro_range = 3
	t.enemy_walk_beats = 2
	return t


func _walk(state: RunState, steps: int) -> void:
	for i: int in steps:
		state.resolve(RunState.Kind.TRAVEL, true)


func _beats(state: RunState, n: int) -> void:
	for i: int in n:
		state.on_beat()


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


func _test_attack_defeats_enemy_heals_and_resumes_travel() -> void:
	var state := RunState.new(_tuning())
	var defeated: Array[int] = []
	var healed: Array[int] = []
	state.enemy_defeated.connect(func(e: int) -> void: defeated.append(e))
	state.hero_healed.connect(func(hp: int) -> void: healed.append(hp))
	_walk(state, 3)
	state.resolve(RunState.Kind.BLOCK, false)
	_check(state.hero_hp == 2, "missed block hurts")
	_check(not state.attack_would_kill(), "2 hp enemy survives one attack")
	state.resolve(RunState.Kind.ATTACK, true)
	_check(state.enemy_hp[0] == 1 and state.attack_would_kill(), "attack removes 1 hp; next one kills")
	state.resolve(RunState.Kind.ATTACK, true)
	_check(defeated == [0] and state.active_enemy == -1 and state.enemies_defeated == 1, "enemy defeated at 0 hp")
	_check(healed == [3] and state.hero_hp == 3, "defeating an enemy heals 1, got %s" % str(healed))
	_check(state.next_kinds() == [RunState.Kind.TRAVEL], "travel notes resume")
	_walk(state, 1)
	_check(state.step == 4, "hero walks onto the defeated enemy's step")


func _test_block_miss_hurts_and_can_lose() -> void:
	var state := RunState.new(_tuning())
	var reasons: Array[String] = []
	state.lost.connect(func(r: String) -> void: reasons.append(r))
	_walk(state, 3)
	state.resolve(RunState.Kind.BLOCK, true)
	_check(state.hero_hp == 3, "blocked hit costs nothing")
	for i: int in 3:
		state.resolve(RunState.Kind.BLOCK, false)
	_check(state.finished and reasons == ["Defeated"], "0 hp loses with Defeated")
	state.resolve(RunState.Kind.BLOCK, false)
	_check(state.hero_hp == 0, "no damage after the run ended")


func _test_misses_that_dont_matter() -> void:
	var state := RunState.new(_tuning())
	state.resolve(RunState.Kind.TRAVEL, false)
	_check(state.step == 0, "missed travel doesn't move")
	state.resolve(RunState.Kind.BLOCK, false)
	_check(state.hero_hp == 3, "block note without an enemy can't hurt")
	_walk(state, 3)
	state.resolve(RunState.Kind.ATTACK, false)
	_check(state.enemy_hp[0] == 2 and state.hero_hp == 3, "missed attack changes nothing")


func _test_enemy_approaches_on_beats() -> void:
	var state := RunState.new(_tuning())   # enemy at 4, aggro 3, walks every 2 beats
	var moves: Array[int] = []
	var engaged: Array[int] = []
	state.enemy_moved.connect(func(_e: int, p: int) -> void: moves.append(p))
	state.engaged.connect(func(e: int) -> void: engaged.append(e))
	_check(not state.is_enemy_approaching(0), "enemy 4 steps away is outside aggro 3")
	_beats(state, 4)
	_check(moves.is_empty(), "no movement out of range, got %s" % str(moves))
	_walk(state, 1)
	_check(state.is_enemy_approaching(0), "enemy now in range")
	_beats(state, 1)
	_check(moves.is_empty(), "moves only every 2nd beat")
	_beats(state, 1)
	_check(moves == [3], "enemy steps to 3, got %s" % str(moves))
	_beats(state, 2)
	_check(moves == [3, 2] and engaged == [0], "enemy walks up to hero and engages, moves=%s" % str(moves))
	_walk(state, 3)
	_check(state.step == 1, "hero can't walk through an engaged enemy")


func _test_enemies_freeze_during_fight_and_dont_stack() -> void:
	var t := _tuning()
	t.first_enemy_step = 3
	t.enemy_gap_min = 1
	t.enemy_gap_max = 1
	t.aggro_range = 5
	var state := RunState.new(t)   # enemies at 3, 4, 5, ...
	_walk(state, 1)
	_beats(state, 2)
	_check(state.active_enemy == 0, "nearest enemy engages")
	var before: Array[int] = state.enemy_pos.duplicate()
	_beats(state, 6)
	_check(state.enemy_pos == before, "everyone freezes during a fight")
	for i: int in state.enemy_pos.size():
		for j: int in range(i + 1, state.enemy_pos.size()):
			if state.is_enemy_alive(i) and state.is_enemy_alive(j):
				_check(state.enemy_pos[i] != state.enemy_pos[j], "two enemies never share a step")


func _test_choice_outcomes() -> void:
	# Pick attack (not lethal): enemy -1 and the unpicked block counts as missed.
	var state := RunState.new(_tuning())
	_walk(state, 3)
	state.resolve_choice(RunState.Kind.ATTACK)
	_check(state.enemy_hp[0] == 1 and state.hero_hp == 2, "attack pick trades a hit")
	# Pick attack that kills: no damage taken (and the kill heals).
	state.resolve_choice(RunState.Kind.ATTACK)
	_check(not state.is_enemy_alive(0) and state.hero_hp == 3, "lethal attack pick costs nothing, hp=%d" % state.hero_hp)
	# Pick block: nothing changes.
	state = RunState.new(_tuning())
	_walk(state, 3)
	state.resolve_choice(RunState.Kind.BLOCK)
	_check(state.enemy_hp[0] == 2 and state.hero_hp == 3, "block pick is safe")


func _test_endless_spawning() -> void:
	var t := BeatTuning.new()
	t.aggro_range = 0   # keep enemies still; we only test spawning here
	var state := RunState.new(t, 42)
	_check(state.enemy_start[0] == t.first_enemy_step, "first enemy at first_enemy_step")
	_check(state.enemy_start[state.enemy_start.size() - 1] >= t.spawn_ahead, "road populated spawn_ahead steps out")
	for i: int in range(1, state.enemy_start.size()):
		var gap: int = state.enemy_start[i] - state.enemy_start[i - 1]
		if gap < t.enemy_gap_min or gap > t.enemy_gap_max:
			_check(false, "gap %d outside %d-%d" % [gap, t.enemy_gap_min, t.enemy_gap_max])
	# Clear the road for 200 steps: enemies keep coming and get tougher.
	var guard: int = 0
	while state.step < 200 and guard < 5000:
		guard += 1
		if state.active_enemy >= 0:
			state.resolve(RunState.Kind.ATTACK, true)
		else:
			state.resolve(RunState.Kind.TRAVEL, true)
	_check(state.step == 200, "endless road: reached step 200, got %d" % state.step)
	_check(state.enemy_start[state.enemy_start.size() - 1] >= 200 + t.spawn_ahead - 1, "still spawning ahead")
	var n: int = state.enemy_max_hp.size()
	_check(state.enemy_max_hp[n - 1] == t.enemy_hp + (n - 1) / t.enemy_hp_growth_every, "enemy hp grows")
	_check(state.enemy_max_hp[n - 1] > state.enemy_max_hp[0], "later enemies tougher")


func _test_chart() -> void:
	_check(Chart.section_for_bar(0)[0] == "intro" and Chart.section_for_bar(1)[0] == "intro", "2-bar intro")
	_check(Chart.section_for_bar(2)[0] == "verse", "verse after intro")
	var loop: int = Chart.loop_bars()
	_check(Chart.section_for_bar(2 + loop)[0] == "verse", "loop wraps to verse, not intro")
	_check(Chart.section_for_bar(10 + loop * 7)[0] == Chart.section_for_bar(10)[0], "sections repeat every loop")
	var area := Rect2(130, 110, 1020, 350)
	var chart := Chart.new(120.0, area, 114.0, 7)
	var first: Dictionary = chart.next_note()
	_check(is_equal_approx(float(first["time"]), 4.0), "first note after 2-bar intro (4 s), got %f" % first["time"])
	var last_time: float = first["time"]
	var last_pos: Vector2 = first["pos"]
	var grown: Rect2 = area.grow(0.5)
	var ok_order: bool = true
	var ok_area: bool = true
	var ok_gap: bool = true
	for i: int in 2000:   # far past one loop of the song
		var n: Dictionary = chart.next_note()
		if float(n["time"]) <= last_time:
			ok_order = false
		if not grown.has_point(n["pos"]):
			ok_area = false
		if (n["pos"] as Vector2).distance_to(last_pos) < 60.0:
			ok_gap = false
		last_time = n["time"]
		last_pos = n["pos"]
	_check(ok_order, "note times strictly ascending forever")
	_check(ok_area, "positions stay inside the stage area")
	_check(ok_gap, "consecutive targets never overlap")
	_check(last_time > 600.0, "2000 notes go well past 10 minutes (%f s)" % last_time)
