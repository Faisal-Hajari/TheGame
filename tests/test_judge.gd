extends SceneTree

const Judge_ = preload("res://scripts/judge.gd")
const NoteTarget_ = preload("res://scripts/note_target.gd")
const JudgePopup_ = preload("res://scripts/judge_popup.gd")

var _failures: int = 0


func _initialize() -> void:
	_test_grades()
	await _test_note_target()
	await _test_popup()
	print("tests done, failures: ", _failures)
	quit(1 if _failures > 0 else 0)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_failures += 1
		printerr("FAIL: ", msg)


func _test_grades() -> void:
	var t: BeatTuning = BeatTuning.new()
	var cases: Array = [
		[0.0, Judge_.Grade.PERFECT], [0.045, Judge_.Grade.PERFECT], [-0.045, Judge_.Grade.PERFECT],
		[0.046, Judge_.Grade.GOOD], [-0.046, Judge_.Grade.GOOD],
		[0.10, Judge_.Grade.GOOD], [-0.10, Judge_.Grade.GOOD],
		[0.13, Judge_.Grade.MISS], [-0.13, Judge_.Grade.MISS],
		[0.15, Judge_.Grade.NONE], [-0.15, Judge_.Grade.NONE],
	]
	for c: Array in cases:
		var g: int = Judge_.grade(c[0] as float, t)
		_check(g == c[1], "grade(%s) = %d, want %d" % [c[0], g, c[1]])
	_check(Judge_.grade_text(Judge_.Grade.PERFECT) == "Perfect", "text perfect")
	_check(Judge_.grade_text(Judge_.Grade.GOOD) == "Good", "text good")
	_check(Judge_.grade_text(Judge_.Grade.MISS) == "Miss", "text miss")
	_check(Judge_.grade_text(Judge_.Grade.NONE) == "", "text none")
	_check(Judge_.grade_color(Judge_.Grade.PERFECT) != Judge_.grade_color(Judge_.Grade.MISS), "colors differ")


func _test_note_target() -> void:
	var kinds: Array = [RunState.Kind.TRAVEL, RunState.Kind.ATTACK, RunState.Kind.BLOCK]
	for i: int in kinds.size():
		var n: NoteTarget_ = NoteTarget_.new()
		n.setup(2.0, kinds[i] as RunState.Kind, 44.0, 1.0)
		root.add_child(n)
		await process_frame
		n.update_time(1.0)
		n.update_time(1.05)
		_check(n.modulate.a < 1.0 and n.modulate.a > 0.0, "fading in, a=%f" % n.modulate.a)
		n.update_time(1.5)
		_check(is_equal_approx(n.modulate.a, 1.0), "fully visible")
		n.set_kind(RunState.Kind.BLOCK)
		_check(n.kind == RunState.Kind.BLOCK, "set_kind")
		n.finish(i % 2 == 0)
		n.update_time(2.0)
		await create_timer(0.5).timeout
		_check(not is_instance_valid(n), "note %d freed after finish" % i)
	_check(NoteTarget_.color_for(RunState.Kind.TRAVEL) != NoteTarget_.color_for(RunState.Kind.ATTACK), "kind colors differ")


func _test_popup() -> void:
	var p: JudgePopup_ = JudgePopup_.new()
	p.setup("Perfect", Color.YELLOW)
	root.add_child(p)
	await process_frame
	await create_timer(0.8).timeout
	_check(not is_instance_valid(p), "popup freed")
