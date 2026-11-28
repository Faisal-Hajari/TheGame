extends SceneTree

const Judge_ = preload("res://scripts/judge.gd")
const NoteTarget_ = preload("res://scripts/note_target.gd")
const JudgePopup_ = preload("res://scripts/judge_popup.gd")
const HitBurst_ = preload("res://scripts/hit_burst.gd")

var _failures: int = 0


func _initialize() -> void:
	_test_grades()
	await _test_note_target()
	await _test_popup()
	await _test_burst()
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
	_check(Judge_.grade_color(Judge_.Grade.PERFECT) == Toon.CANDLE, "perfect is candle")
	_check(Judge_.grade_color(Judge_.Grade.GOOD) == Toon.SKY_BLUE, "good is sky blue")


func _test_note_target() -> void:
	var kinds: Array = [RunState.Kind.TRAVEL, RunState.Kind.ATTACK, RunState.Kind.BLOCK]
	for i: int in kinds.size():
		var n: NoteTarget_ = NoteTarget_.new()
		n.setup(2.0, kinds[i] as RunState.Kind, 44.0, 1.0)
		root.add_child(n)
		await process_frame
		n.update_time(1.0)
		n.update_time(1.05)
		_check(n.scale.x < 1.0 and n.scale.x >= 0.6, "popping in, scale=%f" % n.scale.x)
		_check(n.modulate.a < 1.0 and n.modulate.a > 0.0, "fading in, a=%f" % n.modulate.a)
		n.update_time(1.5)
		_check(is_equal_approx(n.modulate.a, 1.0), "fully visible")
		n.set_paired(true)
		n.update_time(1.5)
		n.set_paired(false)
		n.set_kind(RunState.Kind.BLOCK)
		_check(n.kind == RunState.Kind.BLOCK, "set_kind")
		n.finish(i % 2 == 0)
		n.update_time(2.0)
		await create_timer(1.2).timeout   # misses fall off-screen for ~0.8 s
		_check(not is_instance_valid(n), "note %d freed after finish" % i)
	_check(NoteTarget_.color_for(RunState.Kind.TRAVEL) != NoteTarget_.color_for(RunState.Kind.ATTACK), "kind colors differ")
	_check(NoteTarget_.color_for(RunState.Kind.ATTACK) != NoteTarget_.color_for(RunState.Kind.BLOCK), "attack/block colors differ")
	_check(NoteTarget_.color_for(RunState.Kind.TRAVEL) == Toon.LEAF, "travel is leaf")
	var scratch: Node2D = Node2D.new()
	root.add_child(scratch)
	scratch.draw.connect(func() -> void:
		for k: int in 3:
			NoteTarget_.draw_icon(scratch, Vector2(50, 50), k as RunState.Kind, 30.0))
	scratch.queue_redraw()
	await process_frame
	scratch.queue_free()


func _test_popup() -> void:
	var p: JudgePopup_ = JudgePopup_.new()
	p.setup("Perfect", Color.YELLOW)
	root.add_child(p)
	await process_frame
	await create_timer(0.8).timeout
	_check(not is_instance_valid(p), "popup freed")


func _test_burst() -> void:
	for strength: float in [0.3, 1.0]:
		var b: HitBurst_ = HitBurst_.new()
		b.setup(Toon.CANDLE, strength)
		root.add_child(b)
		await process_frame
		_check(is_instance_valid(b), "burst alive at start")
		await create_timer(0.8).timeout
		_check(not is_instance_valid(b), "burst freed")
