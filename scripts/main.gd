extends Node2D
## Beat Road: click pop-up targets on the beat to walk, fight and block.
## Owns the screens (title / playing / result), spawns and judges targets,
## ticks enemy movement on the beat, and wires RunState rules to the visuals.

enum Phase { TITLE, PLAYING, RESULT }

## Where targets may appear (above the road strip at y 520).
const STAGE_AREA := Rect2(130, 110, 1020, 350)
const CHART_SEED: int = 7
## Seconds between the run ending and the result screen.
const RESULT_DELAY: float = 1.2
## Ignore clicks this long after the result appears, so a frantic last click doesn't restart.
const RESULT_CLICK_GUARD_MS: int = 400

@export var tuning: BeatTuning
## Debug: hits every target perfectly, starts immediately. Used by tests and captures.
@export var autoplay: bool = false

var _phase: Phase = Phase.TITLE
var _state: RunState
var _song: AudioStreamWAV
var _times: PackedFloat64Array
var _positions: PackedVector2Array
var _next_note: int = 0
var _last_beat: int = -1
var _active: Array[NoteTarget] = []
var _pair_rng := RandomNumberGenerator.new()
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
var _scroll: float = 0.0

var _conductor: Conductor
var _background: StageBackground
var _notes_layer: Node2D
var _path_view: PathView
var _hud: Hud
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

	_background = StageBackground.new()
	add_child(_background)

	_path_view = PathView.new()
	add_child(_path_view)

	_notes_layer = Node2D.new()
	add_child(_notes_layer)

	_hud = Hud.new()
	add_child(_hud)

	_sfx_tick = _make_sfx(SongSynth.make_tick(), -6.0)
	_sfx_thud = _make_sfx(SongSynth.make_thud(), -2.0)

	_hud.show_title()
	if autoplay:
		_start_run()


func _process(delta: float) -> void:
	if _phase != Phase.PLAYING:
		return
	_conductor.tick(delta)
	_now = _conductor.song_time()
	if not _state.finished:
		_tick_beats()
		_spawn_notes()
	_update_notes()
	_background.set_song_time(_now, tuning.bpm)
	_path_view.set_song_time(_now, tuning.bpm)
	_scroll = lerpf(_scroll, _state.step * tuning.step_px, 1.0 - exp(-6.0 * delta))
	_background.set_scroll(_scroll)
	_hud.set_stats(_score, _combo, _state.hero_hp, tuning.hero_max_hp)
	if _end_timer >= 0.0:
		_end_timer -= delta
		if _end_timer < 0.0:
			_show_result()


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


func _start_run() -> void:
	for child: Node in _notes_layer.get_children():
		child.queue_free()
	_active.clear()
	_state = RunState.new(tuning)
	_state.stepped.connect(_path_view.on_stepped)
	_state.enemy_moved.connect(_path_view.on_enemy_moved)
	_state.engaged.connect(_on_engaged)
	_state.enemy_damaged.connect(_on_enemy_damaged)
	_state.enemy_defeated.connect(_on_enemy_defeated)
	_state.hero_damaged.connect(_on_hero_damaged)
	_state.blocked.connect(_path_view.on_blocked)
	_state.won.connect(_on_run_over.bind("Cleared!"))
	_state.lost.connect(_on_run_over)
	_path_view.reset(_state, tuning)
	_background.set_fight(false)
	_pair_rng.seed = CHART_SEED + 1
	_next_note = 0
	_last_beat = -1
	_score = 0
	_combo = 0
	_max_combo = 0
	_perfects = 0
	_goods = 0
	_misses = 0
	_end_timer = -1.0
	_now = 0.0
	_scroll = 0.0
	_phase = Phase.PLAYING
	_hud.show_run()
	_conductor.play(_song)


func _approach_time() -> float:
	return tuning.approach_beats * 60.0 / tuning.bpm


## Enemies move on the beat; run every beat boundary crossed since last frame.
func _tick_beats() -> void:
	var beat: int = floori(_now * tuning.bpm / 60.0)
	while _last_beat < beat and not _state.finished:
		_last_beat += 1
		_state.on_beat()


func _spawn_notes() -> void:
	var lead: float = _approach_time()
	while _next_note < _times.size() and _times[_next_note] - lead <= _now:
		var note: NoteTarget = _add_note(_times[_next_note], RunState.Kind.TRAVEL, _positions[_next_note])
		_apply_kinds(note, _state.next_kinds())
		_next_note += 1


func _add_note(time: float, kind: RunState.Kind, pos: Vector2) -> NoteTarget:
	var note := NoteTarget.new()
	note.setup(time, kind, tuning.note_radius, _approach_time())
	note.position = pos
	_notes_layer.add_child(note)
	# Earlier targets draw on top of later ones.
	_notes_layer.move_child(note, 0)
	_active.append(note)
	return note


## Gives `note` the first kind; for a choice beat adds a partner far away on the other side.
func _apply_kinds(note: NoteTarget, kinds: Array[RunState.Kind]) -> void:
	note.set_kind(kinds[0])
	if kinds.size() < 2:
		return
	var partner: NoteTarget = _add_note(note.hit_time, kinds[1], note.position)
	var margin: float = maxf(0.0, (STAGE_AREA.size.x - tuning.choice_min_distance) * 0.5)
	var left := Vector2(_pair_rng.randf_range(STAGE_AREA.position.x, STAGE_AREA.position.x + margin),
			_pair_rng.randf_range(STAGE_AREA.position.y, STAGE_AREA.end.y))
	var right := Vector2(_pair_rng.randf_range(STAGE_AREA.end.x - margin, STAGE_AREA.end.x),
			_pair_rng.randf_range(STAGE_AREA.position.y, STAGE_AREA.end.y))
	if _pair_rng.randf() < 0.5:
		note.position = left
		partner.position = right
	else:
		note.position = right
		partner.position = left
	note.set_paired(true)
	partner.set_paired(true)


func _update_notes() -> void:
	for note: NoteTarget in _active.duplicate():
		note.update_time(_now)
		if autoplay and _now >= note.hit_time:
			_judge(note, Judge.Grade.PERFECT)
		elif _now - note.hit_time > tuning.miss_window:
			_judge(note, Judge.Grade.MISS)


## Judges the earliest target under the cursor whose timing window contains `time`.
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
	var color: Color = Judge.grade_color(grade)
	var burst := HitBurst.new()
	burst.setup(NoteTarget.color_for(note.kind) if hit else color,
			1.0 if grade == Judge.Grade.PERFECT else (0.6 if hit else 0.3))
	burst.position = note.position
	_notes_layer.add_child(burst)
	var popup := JudgePopup.new()
	popup.setup(Judge.grade_text(grade), color)
	popup.position = note.position + Vector2(0, -note.radius - 12)
	_notes_layer.add_child(popup)
	note.finish(hit)
	_state.resolve(note.kind, hit)


func _on_engaged(enemy: int) -> void:
	# Targets already on screen become the enemy's pattern.
	for note: NoteTarget in _active.duplicate():
		if note.kind == RunState.Kind.TRAVEL:
			_apply_kinds(note, _state.next_kinds())
	_background.set_fight(true)
	_path_view.on_engaged(enemy)


func _on_enemy_damaged(enemy: int, hp: int) -> void:
	_background.flash(Toon.CANDLE, 0.35)
	_path_view.on_enemy_damaged(enemy, hp)


func _on_enemy_defeated(enemy: int) -> void:
	# Pending fight targets become one travel target per beat again.
	var seen_times: Dictionary[float, bool] = {}
	for note: NoteTarget in _active.duplicate():
		if note.kind == RunState.Kind.TRAVEL:
			continue
		if seen_times.has(note.hit_time):
			_active.erase(note)
			note.queue_free()
			continue
		seen_times[note.hit_time] = true
		note.set_kind(RunState.Kind.TRAVEL)
		note.set_paired(false)
	_background.set_fight(false)
	_path_view.on_enemy_defeated(enemy)


func _on_hero_damaged(hp: int) -> void:
	_sfx_thud.play()
	_background.flash(Toon.RED, 0.8)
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
	_background.set_fight(false)
	_result_ms = Time.get_ticks_msec()
	_hud.show_result(_result_title == "Cleared!", _result_title, PackedStringArray([
		"Score %d    Accuracy %.0f%%    Max combo %d" % [_score, _accuracy(), _max_combo],
		"Perfect %d   Good %d   Miss %d   Road %d / %d" % [
				_perfects, _goods, _misses, _state.step, tuning.path_length],
	]))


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
