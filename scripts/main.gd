extends Node2D
## Beat Road: click pop-up targets on the beat to walk, fight and block.
## Owns the screens (title / playing / result), spawns and judges notes, and
## wires RunState rules to the PathView visuals.

enum Phase { TITLE, PLAYING, RESULT }

const SCREEN := Vector2(1280, 720)
## Where targets may appear (above the road strip at y 520).
const STAGE_AREA := Rect2(130, 110, 1020, 350)
const STAGE_HEIGHT: float = 520.0
const CHART_SEED: int = 7
## Seconds between the run ending and the result screen.
const RESULT_DELAY: float = 1.2
## Ignore clicks this long after the result appears, so a frantic last click doesn't restart.
const RESULT_CLICK_GUARD_MS: int = 400

@export var tuning: BeatTuning
## Debug: hits every note perfectly, starts immediately. Used by tests and captures.
@export var autoplay: bool = false

var _phase: Phase = Phase.TITLE
var _state: RunState
var _song: AudioStreamWAV
var _times: PackedFloat64Array
var _positions: PackedVector2Array
var _next_note: int = 0
var _active: Array[NoteTarget] = []
var _score: int = 0
var _combo: int = 0
var _max_combo: int = 0
var _perfects: int = 0
var _goods: int = 0
var _misses: int = 0
var _result_title: String = ""
var _result_ms: int = 0
var _end_timer: float = -1.0
var _now: float = 0.0

var _conductor: Conductor
var _notes_layer: Node2D
var _path_view: PathView
var _hud: Node2D
var _sfx_tick: AudioStreamPlayer
var _sfx_thud: AudioStreamPlayer


func _ready() -> void:
	if tuning == null:
		tuning = BeatTuning.new()
	_song = SongSynth.build_song(tuning.bpm)
	_times = Chart.note_times(tuning.bpm)
	_positions = Chart.note_positions(_times.size(), STAGE_AREA, tuning.note_radius * 2.6, CHART_SEED)

	_conductor = Conductor.new()
	add_child(_conductor)
	_conductor.finished.connect(_on_song_finished)

	_notes_layer = Node2D.new()
	add_child(_notes_layer)

	_path_view = PathView.new()
	add_child(_path_view)

	_hud = Node2D.new()
	_hud.z_index = 10
	_hud.draw.connect(_draw_hud)
	add_child(_hud)

	_sfx_tick = _make_sfx(SongSynth.make_tick(), -6.0)
	_sfx_thud = _make_sfx(SongSynth.make_thud(), -2.0)

	if autoplay:
		_start_run()


func _process(delta: float) -> void:
	if _phase == Phase.PLAYING:
		_conductor.tick(delta)
		_now = _conductor.song_time()
		if not _state.finished:
			_spawn_notes()
		_update_notes()
		if _end_timer >= 0.0:
			_end_timer -= delta
			if _end_timer < 0.0:
				_show_result()
	queue_redraw()
	_hud.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("hit"):
		return
	match _phase:
		Phase.TITLE:
			_start_run()
		Phase.RESULT:
			if Time.get_ticks_msec() - _result_ms > RESULT_CLICK_GUARD_MS:
				_start_run()
		Phase.PLAYING:
			_try_hit(get_global_mouse_position(), _conductor.song_time() + tuning.input_offset)


func _draw() -> void:
	# Stage background pulses on every beat so the tempo is visible.
	var pulse: float = 0.0
	if _phase == Phase.PLAYING:
		var beat_phase: float = fposmod(_now * tuning.bpm / 60.0, 1.0)
		pulse = exp(-beat_phase * 6.0) * 0.06
	draw_rect(Rect2(0, 0, SCREEN.x, STAGE_HEIGHT), Color(0.08, 0.07, 0.15).lightened(pulse))


func _start_run() -> void:
	for child: Node in _notes_layer.get_children():
		child.queue_free()
	_active.clear()
	_state = RunState.new(tuning)
	_state.stepped.connect(_path_view.on_stepped)
	_state.engaged.connect(_on_engaged)
	_state.enemy_damaged.connect(_path_view.on_enemy_damaged)
	_state.enemy_defeated.connect(_on_enemy_defeated)
	_state.hero_damaged.connect(_on_hero_damaged)
	_state.blocked.connect(_path_view.on_blocked)
	_state.won.connect(_on_run_over.bind("Cleared!"))
	_state.lost.connect(_on_run_over)
	_path_view.reset(_state, tuning)
	_next_note = 0
	_score = 0
	_combo = 0
	_max_combo = 0
	_perfects = 0
	_goods = 0
	_misses = 0
	_end_timer = -1.0
	_now = 0.0
	_phase = Phase.PLAYING
	_conductor.play(_song)


func _approach_time() -> float:
	return tuning.approach_beats * 60.0 / tuning.bpm


func _spawn_notes() -> void:
	var lead: float = _approach_time()
	while _next_note < _times.size() and _times[_next_note] - lead <= _now:
		var note := NoteTarget.new()
		note.setup(_times[_next_note], _state.next_kind(), tuning.note_radius, lead)
		note.position = _positions[_next_note]
		_notes_layer.add_child(note)
		# Earlier notes draw on top of later ones.
		_notes_layer.move_child(note, 0)
		_active.append(note)
		_next_note += 1


func _update_notes() -> void:
	for note: NoteTarget in _active.duplicate():
		note.update_time(_now)
		if autoplay and _now >= note.hit_time:
			_judge(note, Judge.Grade.PERFECT)
		elif _now - note.hit_time > tuning.miss_window:
			_judge(note, Judge.Grade.MISS)


## Judges the earliest note under the cursor whose timing window contains `time`.
func _try_hit(pos: Vector2, time: float) -> void:
	var best: NoteTarget = null
	var best_grade: Judge.Grade = Judge.Grade.NONE
	for note: NoteTarget in _active:
		if pos.distance_to(note.position) > note.radius * tuning.click_radius_scale:
			continue
		var grade: Judge.Grade = Judge.grade(time - note.hit_time, tuning)
		if grade == Judge.Grade.NONE:
			continue
		if best == null or note.hit_time < best.hit_time:
			best = note
			best_grade = grade
	if best != null:
		_judge(best, best_grade)


func _judge(note: NoteTarget, grade: Judge.Grade) -> void:
	_active.erase(note)
	var hit: bool = grade == Judge.Grade.PERFECT or grade == Judge.Grade.GOOD
	match grade:
		Judge.Grade.PERFECT:
			_perfects += 1
			_score += tuning.perfect_score
		Judge.Grade.GOOD:
			_goods += 1
			_score += tuning.good_score
		_:
			_misses += 1
	if hit:
		_combo += 1
		_max_combo = maxi(_max_combo, _combo)
		_sfx_tick.play()
	else:
		_combo = 0
	var popup := JudgePopup.new()
	popup.setup(Judge.grade_text(grade), Judge.grade_color(grade))
	popup.position = note.position + Vector2(0, -note.radius - 12)
	_notes_layer.add_child(popup)
	note.finish(hit)
	_state.resolve(note.kind, hit)


func _on_engaged(enemy: int) -> void:
	# Notes already on screen become the enemy's pattern.
	for note: NoteTarget in _active:
		if note.kind == RunState.Kind.TRAVEL:
			note.set_kind(_state.next_kind())
	_path_view.on_engaged(enemy)


func _on_enemy_defeated(enemy: int) -> void:
	for note: NoteTarget in _active:
		if note.kind != RunState.Kind.TRAVEL:
			note.set_kind(RunState.Kind.TRAVEL)
	_path_view.on_enemy_defeated(enemy)


func _on_hero_damaged(hp: int) -> void:
	_sfx_thud.play()
	_path_view.on_hero_damaged(hp)


func _on_run_over(title: String) -> void:
	_result_title = title
	_end_timer = RESULT_DELAY


func _on_song_finished() -> void:
	if _phase == Phase.PLAYING and _state != null:
		_state.time_up()


func _show_result() -> void:
	_phase = Phase.RESULT
	_conductor.stop()
	for note: NoteTarget in _active:
		note.finish(false)
	_active.clear()
	_result_ms = Time.get_ticks_msec()


func _make_sfx(stream: AudioStream, volume_db: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	player.max_polyphony = 4
	add_child(player)
	return player


func _accuracy() -> float:
	var judged: int = _perfects + _goods + _misses
	if judged == 0:
		return 0.0
	return (_perfects + 0.5 * _goods) / judged * 100.0


# --- HUD ---------------------------------------------------------------------

func _draw_hud() -> void:
	match _phase:
		Phase.TITLE:
			_draw_title()
		Phase.PLAYING:
			_draw_run_hud()
		Phase.RESULT:
			_draw_run_hud()
			_draw_result()


func _text(pos: Vector2, text: String, size: int, color: Color = Color.WHITE,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	var font: Font = ThemeDB.fallback_font
	_hud.draw_string_outline(font, pos, text, align, width, size, maxi(4, size / 6), Color(0, 0, 0, 0.85))
	_hud.draw_string(font, pos, text, align, width, size, color)


func _draw_run_hud() -> void:
	_text(Vector2(24, 44), "Score %d" % _score, 30)
	if _combo >= 2:
		_text(Vector2(24, 80), "Combo x%d" % _combo, 22, Color(1, 0.85, 0.4))
	# Hero HP pips, top right.
	for i: int in tuning.hero_max_hp:
		var rect := Rect2(SCREEN.x - 40 - (tuning.hero_max_hp - i) * 30, 22, 22, 22)
		if i < _state.hero_hp:
			_hud.draw_rect(rect, Color(1, 0.3, 0.35))
		else:
			_hud.draw_rect(rect, Color(1, 0.3, 0.35, 0.6), false, 2.0)


func _draw_overlay() -> void:
	_hud.draw_rect(Rect2(Vector2.ZERO, SCREEN), Color(0, 0, 0, 0.6))


func _draw_title() -> void:
	_draw_overlay()
	_text(Vector2(0, 190), "BEAT ROAD", 80, Color(0.5, 0.9, 1), HORIZONTAL_ALIGNMENT_CENTER, SCREEN.x)
	_text(Vector2(0, 250), "Click each circle as its ring closes - on the beat.", 26,
			Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, SCREEN.x)
	var legend: Array = [
		[RunState.Kind.TRAVEL, "Walk", "hit to step forward"],
		[RunState.Kind.ATTACK, "Attack", "hit to damage the enemy"],
		[RunState.Kind.BLOCK, "Block", "miss it and the enemy hits you"],
	]
	for i: int in legend.size():
		var center := Vector2(SCREEN.x / 2.0 - 360 + i * 360, 360)
		NoteTarget.draw_icon(_hud, center, legend[i][0], 38.0)
		_text(center + Vector2(-160, 76), legend[i][1], 26, NoteTarget.color_for(legend[i][0]),
				HORIZONTAL_ALIGNMENT_CENTER, 320)
		_text(center + Vector2(-160, 104), legend[i][2], 18, Color(0.85, 0.85, 0.9),
				HORIZONTAL_ALIGNMENT_CENTER, 320)
	_text(Vector2(0, 560), "Reach the flag before the song ends.   Click to start", 28,
			Color(1, 0.9, 0.5), HORIZONTAL_ALIGNMENT_CENTER, SCREEN.x)


func _draw_result() -> void:
	_draw_overlay()
	var won: bool = _result_title == "Cleared!"
	_text(Vector2(0, 230), _result_title, 72, Color(0.5, 1, 0.6) if won else Color(1, 0.45, 0.4),
			HORIZONTAL_ALIGNMENT_CENTER, SCREEN.x)
	_text(Vector2(0, 300), "Score %d    Accuracy %.0f%%    Max combo %d" % [_score, _accuracy(), _max_combo],
			28, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, SCREEN.x)
	_text(Vector2(0, 340), "Perfect %d   Good %d   Miss %d   Road %d / %d" % [
			_perfects, _goods, _misses, _state.step, tuning.path_length],
			22, Color(0.85, 0.85, 0.9), HORIZONTAL_ALIGNMENT_CENTER, SCREEN.x)
	_text(Vector2(0, 420), "Click to play again", 30, Color(1, 0.9, 0.5), HORIZONTAL_ALIGNMENT_CENTER, SCREEN.x)
