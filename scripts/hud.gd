class_name Hud
extends Node2D
## Screen-space HUD (1280x720): run stats, title screen and result screen, all drawn in code.

enum Mode { NONE, TITLE, RUN, RESULT }

const SCREEN := Vector2(1280.0, 720.0)
const POP_DECAY: float = 4.0

var _mode: Mode = Mode.NONE
var _t: float = 0.0
var _stats_seen: bool = false
var _score: int = 0
var _combo: int = 0
var _distance: int = 0
var _distance_pop: float = 0.0
var _hp: int = 0
var _max_hp: int = 0
var _score_pop: float = 0.0
var _combo_pop: float = 0.0
var _heart_pop: Array[float] = []   # 1 -> 0 after a heart is regained
var _heart_hurt: Array[float] = []  # 1 -> 0 after a heart is lost
var _won: bool = false
var _result_title: String = ""
var _result_lines: PackedStringArray = PackedStringArray()


func _init() -> void:
	z_index = 20


func show_title() -> void:
	_mode = Mode.TITLE
	_t = 0.0
	queue_redraw()


func show_run() -> void:
	_mode = Mode.RUN
	_t = 0.0
	_stats_seen = false
	queue_redraw()


func show_result(won: bool, title: String, lines: PackedStringArray) -> void:
	_mode = Mode.RESULT
	_t = 0.0
	_won = won
	_result_title = title
	_result_lines = lines
	queue_redraw()


## Steps travelled on the endless road; shown under the score.
func set_distance(steps: int) -> void:
	if steps != _distance and _stats_seen:
		_distance_pop = 1.0
	_distance = steps


## Called every frame while running; changes trigger bounces.
func set_stats(score: int, combo: int, hp: int, max_hp: int) -> void:
	if max_hp != _max_hp:
		_max_hp = max_hp
		_heart_pop.resize(maxi(max_hp, 0))
		_heart_hurt.resize(maxi(max_hp, 0))
		_heart_pop.fill(0.0)
		_heart_hurt.fill(0.0)
	if _stats_seen:
		if score != _score:
			_score_pop = 1.0
		if combo != _combo and combo > 0:
			_combo_pop = 1.0
		if hp < _hp:
			for i: int in range(maxi(hp, 0), mini(_hp, _max_hp)):
				_heart_hurt[i] = 1.0
		elif hp > _hp:
			for i: int in range(maxi(_hp, 0), mini(hp, _max_hp)):
				_heart_pop[i] = 1.0
	_stats_seen = true
	_score = score
	_combo = combo
	_hp = hp


func _process(delta: float) -> void:
	if _mode == Mode.NONE:
		return
	_t += delta
	var step: float = delta * POP_DECAY
	_score_pop = maxf(0.0, _score_pop - step)
	_distance_pop = maxf(0.0, _distance_pop - step)
	_combo_pop = maxf(0.0, _combo_pop - step)
	for i: int in _heart_pop.size():
		_heart_pop[i] = maxf(0.0, _heart_pop[i] - step)
		_heart_hurt[i] = maxf(0.0, _heart_hurt[i] - step * 0.6)
	queue_redraw()


func _draw() -> void:
	match _mode:
		Mode.RUN:
			_draw_run()
		Mode.TITLE:
			_draw_title()
		Mode.RESULT:
			_draw_result()


# --- helpers -------------------------------------------------------------

## Centered outlined text scaled about its baseline-centre.
func _ctext(cx: float, y: float, text: String, size: int, color: Color, s: float = 1.0) -> void:
	draw_set_transform(Vector2(cx, y), 0.0, Vector2(s, s))
	Toon.draw_text(self, Vector2(-600.0, 0.0), text, size, color, HORIZONTAL_ALIGNMENT_CENTER, 1200.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _ltext(x: float, y: float, text: String, size: int, color: Color, s: float = 1.0) -> void:
	draw_set_transform(Vector2(x, y), 0.0, Vector2(s, s))
	Toon.draw_text(self, Vector2.ZERO, text, size, color)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _ease_out_back(t: float) -> float:
	var c: float = clampf(t, 0.0, 1.0) - 1.0
	return 1.0 + 2.70158 * c * c * c + 1.70158 * c * c


static func heart_points(center: Vector2, size: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i: int in 36:
		var a: float = TAU * i / 36.0
		var x: float = 16.0 * pow(sin(a), 3.0)
		var y: float = -(13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a))
		pts.append(center + Vector2(x, y + 1.0) * (size / 34.0))
	return pts


func _draw_heart(center: Vector2, size: float, filled: bool, hurt: float, pop: float) -> void:
	var s: float = size
	var c: Vector2 = center
	if hurt > 0.0:
		s *= 1.0 + 0.35 * hurt
		c += Vector2(sin(hurt * 40.0) * 4.0 * hurt, 0.0)
	if pop > 0.0:
		s *= 1.0 + 0.5 * pop
	var pts: PackedVector2Array = heart_points(c, s)
	if filled:
		Toon.draw_shape(self, pts, Toon.RED, 3.0)
		draw_circle(c + Vector2(-s * 0.2, -s * 0.12), s * 0.07, Toon.highlight(Toon.RED, 0.6))
		draw_arc(c + Vector2(0.0, s * 0.04), s * 0.34, 0.5, 1.5, 8, Toon.shade(Toon.RED, 0.35), 3.0, true)
	else:
		Toon.draw_shape(self, pts, Color(Toon.INK, 0.45), 3.0)
		if hurt > 0.0:
			# Crack across the heart that was just lost.
			var crack := PackedVector2Array([
				c + Vector2(0.0, -s * 0.3), c + Vector2(-s * 0.1, -s * 0.05),
				c + Vector2(s * 0.1, s * 0.1), c + Vector2(0.0, s * 0.4)])
			draw_polyline(crack, Toon.CREAM, 3.0, true)


# --- run -----------------------------------------------------------------

## Everything stays in the top 64 px: targets start below that, and the HUD draws above them.
func _draw_run() -> void:
	var sp: float = _score_pop * _score_pop
	_ltext(28.0, 22.0, "SCORE", 15, Toon.highlight(Toon.PLUM_LIGHT, 0.45))
	_ltext(28.0, 58.0, str(_score), 38, Toon.CREAM, 1.0 + 0.18 * sp)
	var dp: float = _distance_pop * _distance_pop
	_ltext(200.0, 22.0, "DISTANCE", 15, Toon.highlight(Toon.PLUM_LIGHT, 0.45))
	_ltext(200.0, 58.0, "%d" % _distance, 38, Toon.SKY_BLUE, 1.0 + 0.15 * dp)
	if _combo >= 2:
		var tier: int = _combo / 10
		var size: int = mini(30 + tier * 3, 40)
		var color: Color = Toon.CANDLE if tier >= 1 else Toon.CREAM
		var cp: float = _combo_pop * _combo_pop
		_ctext(SCREEN.x * 0.5, 48.0, "%d COMBO" % _combo, size, color, 1.0 + 0.22 * cp)
	for i: int in _max_hp:
		var cx: float = SCREEN.x - 40.0 - (_max_hp - 1 - i) * 42.0
		_draw_heart(Vector2(cx, 38.0), 34.0, i < _hp, _heart_hurt[i], _heart_pop[i] * _heart_pop[i])


# --- title ---------------------------------------------------------------

func _draw_overlay(alpha: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, SCREEN), Color(Toon.INK, alpha))


func _draw_pulse(y: float, text: String) -> void:
	var s: float = 1.0 + 0.06 * sin(_t * 4.0)
	_ctext(SCREEN.x * 0.5, y, text, 34, Toon.CANDLE.lerp(Toon.CREAM, 0.5 + 0.5 * sin(_t * 4.0)), s)


func _draw_title() -> void:
	_draw_overlay(0.72)
	var pop: float = 0.6 + 0.4 * _ease_out_back(_t / 0.45)
	var bob: float = sin(_t * 2.0) * 3.0
	var cx: float = SCREEN.x * 0.5
	draw_set_transform(Vector2(cx, 150.0 + bob), sin(_t * 1.5) * 0.015, Vector2(pop, pop))
	# Ribbon tails, then banner.
	for sx: float in [-1.0, 1.0]:
		var tail := PackedVector2Array([
			Vector2(sx * 430.0, -38.0), Vector2(sx * 520.0, -38.0), Vector2(sx * 490.0, 10.0),
			Vector2(sx * 520.0, 58.0), Vector2(sx * 430.0, 58.0)])
		Toon.draw_shape(self, tail, Toon.shade(Toon.RED, 0.35), 5.0)
	var banner := PackedVector2Array([
		Vector2(-440.0, -66.0), Vector2(0.0, -76.0), Vector2(440.0, -66.0),
		Vector2(440.0, 66.0), Vector2(0.0, 74.0), Vector2(-440.0, 66.0)])
	Toon.draw_shape(self, banner, Toon.RED, 6.0)
	draw_rect(Rect2(-432.0, 38.0, 864.0, 24.0), Toon.shade(Toon.RED, 0.3))
	draw_polyline(PackedVector2Array([Vector2(-440.0, 66.0), Vector2(0.0, 74.0), Vector2(440.0, 66.0)]), Toon.INK, 6.0, true)
	draw_polyline(PackedVector2Array([Vector2(-420.0, -52.0), Vector2(0.0, -62.0), Vector2(420.0, -52.0)]), Toon.highlight(Toon.RED, 0.45), 3.0, true)
	Toon.draw_text(self, Vector2(-600.0, 32.0), "BEAT ROAD", 100, Toon.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 1200.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Plum panel so the inked text sits on something lighter than its outline.
	Toon.draw_panel(self, Rect2(214.0, 244.0, 852.0, 392.0), Toon.PLUM_DARK)
	_ctext(cx, 296.0, "Click each target as its ring closes - on the beat.", 28, Toon.CREAM)
	var rows: Array = [
		[RunState.Kind.TRAVEL, "Walk", "hit to step forward"],
		[RunState.Kind.ATTACK, "Attack", "hit to damage the enemy"],
		[RunState.Kind.BLOCK, "Block", "miss it and the enemy hits you"],
	]
	for i: int in rows.size():
		var y: float = 364.0 + i * 74.0
		var kind: RunState.Kind = rows[i][0] as RunState.Kind
		NoteTarget.draw_icon(self, Vector2(330.0, y), kind, 30.0)
		_ltext(382.0, y + 9.0, rows[i][1] as String, 30, NoteTarget.color_for(kind))
		_ltext(512.0, y + 9.0, rows[i][2] as String, 26, Toon.CREAM)
	_ctext(cx, 594.0, "Two at once? Pick one. Attack and you take the hit (unless it finishes", 22, Toon.SKY_BLUE)
	_ctext(cx, 620.0, "the enemy), or block. Missed targets fall away. How far can you go?", 22, Toon.SKY_BLUE)
	_draw_pulse(684.0, "Click to start")


# --- result --------------------------------------------------------------

func _draw_result() -> void:
	_draw_overlay(0.6)
	var cx: float = SCREEN.x * 0.5
	var pop: float = 0.5 + 0.5 * _ease_out_back(_t / 0.4)
	var color: Color = Toon.LEAF if _won else Toon.RED
	Toon.draw_panel(self, Rect2(190.0, 120.0, 900.0, 250.0 + _result_lines.size() * 46.0), Toon.PLUM_DARK)
	_ctext(cx, 236.0, _result_title, 84, color, pop)
	for i: int in _result_lines.size():
		_ctext(cx, 318.0 + i * 46.0, _result_lines[i], 30, Toon.CREAM)
	_draw_pulse(530.0, "Click to play again")
