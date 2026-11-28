class_name PathView
extends Node2D
## Bottom strip (y 520..720): the hero walks a side-scrolling road, fights enemies, reaches the flag.
## Purely cosmetic: driven by RunState signals through the on_* handlers, never changes state.

const BAND_TOP: float = 520.0
const BAND_BOTTOM: float = 720.0
const SCREEN_W: float = 1280.0
const GROUND_Y: float = 650.0
const STEP_TIME: float = 0.15
const DEFEAT_TIME: float = 0.4

const COL_BG := Color(0.1, 0.09, 0.17)
const COL_FAR := Color(0.14, 0.12, 0.24)
const COL_GROUND := Color(0.2, 0.17, 0.3)
const COL_TICK := Color(0.36, 0.32, 0.5)
const COL_HERO := Color(0.2, 0.9, 1.0)
const COL_ENEMY := Color(0.9, 0.2, 0.25)
const COL_FLAG := Color(0.3, 0.9, 0.45)
const COL_SHIELD := Color(1.0, 0.82, 0.25)

@export_group("Look")
## Screen x where the hero is kept.
@export var hero_screen_x: float = 300.0
## Peak height of the hop on each step (px).
@export var hop_height: float = 14.0
## Camera follow speed (higher = snappier).
@export var camera_follow: float = 8.0
## Max screen shake in px when the hero is hit.
@export var shake_strength: float = 6.0
## How far the hero lunges when striking (px).
@export var lunge_distance: float = 22.0

var _state: RunState
var _tuning: BeatTuning
var _ready_to_draw: bool = false

var _hero_x: float = 0.0
var _move_from: float = 0.0
var _move_to: float = 0.0
var _move_t: float = 1.0
var _cam: float = 0.0
var _hero_flash: float = 0.0
var _hero_lunge: float = 0.0
var _shield_t: float = 0.0
var _shake: float = 0.0
var _shake_off: Vector2 = Vector2.ZERO
var _won_pulse: float = 0.0

var _enemy_flash: Array[float] = []
var _enemy_wiggle: Array[float] = []
var _enemy_alert: Array[float] = []
var _enemy_lunge: Array[float] = []
## 0 while alive, counts up to DEFEAT_TIME once defeated.
var _enemy_dying: Array[float] = []
var _enemy_hp_shown: Array[int] = []
var _enemy_gone: Array[bool] = []


func reset(state: RunState, tuning: BeatTuning) -> void:
	_state = state
	_tuning = tuning
	_ready_to_draw = true
	_hero_x = float(state.step) * tuning.step_px
	_move_from = _hero_x
	_move_to = _hero_x
	_move_t = 1.0
	_cam = _hero_x
	_hero_flash = 0.0
	_hero_lunge = 0.0
	_shield_t = 0.0
	_shake = 0.0
	_won_pulse = 0.0
	_shake_off = Vector2.ZERO
	var n: int = tuning.enemy_steps.size()
	_enemy_flash = _filled_float(n)
	_enemy_wiggle = _filled_float(n)
	_enemy_alert = _filled_float(n)
	_enemy_lunge = _filled_float(n)
	_enemy_dying = _filled_float(n)
	_enemy_hp_shown.clear()
	_enemy_gone.clear()
	for i: int in n:
		_enemy_hp_shown.append(state.enemy_hp[i])
		_enemy_gone.append(not state.is_enemy_alive(i))
	queue_redraw()


func on_stepped(step: int) -> void:
	if not _ready_to_draw:
		return
	_move_from = _hero_x
	_move_to = float(step) * _tuning.step_px
	_move_t = 0.0
	if step >= _tuning.path_length:
		_won_pulse = 1.0


func on_engaged(enemy: int) -> void:
	if _valid_enemy(enemy):
		_enemy_alert[enemy] = 1.0


func on_enemy_damaged(enemy: int, hp: int) -> void:
	if not _valid_enemy(enemy):
		return
	_enemy_hp_shown[enemy] = hp
	_enemy_flash[enemy] = 1.0
	_enemy_wiggle[enemy] = 1.0
	_hero_lunge = 1.0


func on_enemy_defeated(enemy: int) -> void:
	if not _valid_enemy(enemy):
		return
	_enemy_hp_shown[enemy] = 0
	_enemy_dying[enemy] = 0.0001
	_hero_lunge = 1.0


func on_hero_damaged(_hp: int) -> void:
	if not _ready_to_draw:
		return
	_hero_flash = 1.0
	_shake = 1.0
	var e: int = _nearest_enemy()
	if e >= 0:
		_enemy_lunge[e] = 1.0


func on_blocked() -> void:
	_shield_t = 1.0


func _process(delta: float) -> void:
	if not _ready_to_draw:
		return
	if _move_t < 1.0:
		_move_t = minf(_move_t + delta / STEP_TIME, 1.0)
		var e: float = 1.0 - pow(1.0 - _move_t, 3.0)
		_hero_x = lerpf(_move_from, _move_to, e)
	_cam = lerpf(_cam, _hero_x, 1.0 - exp(-camera_follow * delta))
	_hero_flash = maxf(_hero_flash - delta / 0.3, 0.0)
	_hero_lunge = maxf(_hero_lunge - delta / 0.22, 0.0)
	_shield_t = maxf(_shield_t - delta / 0.35, 0.0)
	_shake = maxf(_shake - delta / 0.3, 0.0)
	_won_pulse = maxf(_won_pulse - delta / 1.0, 0.0)
	_shake_off = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake_strength * _shake * _shake
	for i: int in _enemy_flash.size():
		_enemy_flash[i] = maxf(_enemy_flash[i] - delta / 0.2, 0.0)
		_enemy_wiggle[i] = maxf(_enemy_wiggle[i] - delta / 0.35, 0.0)
		_enemy_alert[i] = maxf(_enemy_alert[i] - delta / 0.6, 0.0)
		_enemy_lunge[i] = maxf(_enemy_lunge[i] - delta / 0.25, 0.0)
		if _enemy_dying[i] > 0.0 and not _enemy_gone[i]:
			_enemy_dying[i] += delta
			if _enemy_dying[i] >= DEFEAT_TIME:
				_enemy_gone[i] = true
	queue_redraw()


func _draw() -> void:
	if not _ready_to_draw:
		return
	draw_rect(Rect2(0, BAND_TOP, SCREEN_W, BAND_BOTTOM - BAND_TOP), COL_BG)
	_draw_far_hills()
	draw_set_transform(_shake_off)
	_draw_ground()
	_draw_flag()
	for i: int in _enemy_gone.size():
		if not _enemy_gone[i]:
			_draw_enemy(i)
	_draw_hero()
	draw_set_transform(Vector2.ZERO)
	_draw_progress()


func _sx(world_x: float) -> float:
	return world_x - _cam + hero_screen_x


func _draw_far_hills() -> void:
	var par: float = _cam * 0.3
	var base: int = int(floorf(par / 240.0))
	var off: float = par - float(base) * 240.0
	for k: int in 8:
		var x: float = float(k) * 240.0 - off
		var h: float = 40.0 + float(posmod((k + base) * 37, 5)) * 12.0
		draw_rect(Rect2(x, GROUND_Y - h - 20.0, 150.0, h + 20.0), COL_FAR)


func _draw_ground() -> void:
	draw_rect(Rect2(-20, GROUND_Y, SCREEN_W + 40.0, BAND_BOTTOM - GROUND_Y + 20.0), COL_GROUND)
	draw_line(Vector2(0, GROUND_Y), Vector2(SCREEN_W, GROUND_Y), COL_TICK, 3.0)
	var px: float = _tuning.step_px
	var first: int = maxi(0, int(floorf((_cam - hero_screen_x) / px)))
	var last: int = mini(_tuning.path_length, int(ceilf((_cam + SCREEN_W - hero_screen_x) / px)))
	for s: int in range(first, last + 1):
		var x: float = _sx(float(s) * px)
		var major: bool = s % 5 == 0
		draw_line(Vector2(x, GROUND_Y), Vector2(x, GROUND_Y + (22.0 if major else 12.0)), COL_TICK, 2.0)


func _draw_flag() -> void:
	var x: float = _sx(float(_tuning.path_length) * _tuning.step_px)
	if x < -80.0 or x > SCREEN_W + 80.0:
		return
	var pulse: float = 1.0 + _won_pulse * 0.25
	var top: float = GROUND_Y - 90.0 * pulse
	draw_line(Vector2(x, GROUND_Y), Vector2(x, top), Color(0.85, 0.85, 0.9), 4.0)
	var wave: float = sin(Time.get_ticks_msec() / 200.0) * 4.0
	draw_colored_polygon(PackedVector2Array([
		Vector2(x, top), Vector2(x + 44.0, top + 14.0 + wave), Vector2(x, top + 30.0)]), COL_FLAG)


func _draw_enemy(i: int) -> void:
	var step: int = _tuning.enemy_steps[i]
	var x: float = _sx(float(step) * _tuning.step_px)
	if x < -80.0 or x > SCREEN_W + 80.0:
		return
	var dying: float = clampf(_enemy_dying[i] / DEFEAT_TIME, 0.0, 1.0)
	var alpha: float = 1.0 - dying
	var scale_f: float = 1.0 + (sin(dying * PI) * 0.25 if dying > 0.0 else 0.0)
	x += sin(_enemy_wiggle[i] * 18.0) * 8.0 * _enemy_wiggle[i]
	x -= sin(_enemy_lunge[i] * PI) * 40.0
	var y: float = GROUND_Y
	if _enemy_alert[i] > 0.0:
		y -= sin((1.0 - _enemy_alert[i]) * PI * 2.0) * 10.0 * _enemy_alert[i]
	var w: float = 38.0 * scale_f
	var h: float = 46.0 * scale_f
	var body: Color = COL_ENEMY.lerp(Color.WHITE, _enemy_flash[i])
	body.a = alpha
	draw_rect(Rect2(x - w * 0.5, y - h, w, h), body)
	draw_colored_polygon(PackedVector2Array([
		Vector2(x - w * 0.5, y - h), Vector2(x - w * 0.25, y - h - 9.0), Vector2(x, y - h),
		Vector2(x + w * 0.25, y - h - 9.0), Vector2(x + w * 0.5, y - h)]), body)
	var eye := Color(1, 1, 1, alpha)
	draw_circle(Vector2(x - 8.0, y - h * 0.62), 5.0 * scale_f, eye)
	draw_circle(Vector2(x + 8.0, y - h * 0.62), 5.0 * scale_f, eye)
	var pupil := Color(0.15, 0.0, 0.05, alpha)
	draw_circle(Vector2(x - 9.5, y - h * 0.62), 2.0, pupil)
	draw_circle(Vector2(x + 6.5, y - h * 0.62), 2.0, pupil)
	if dying <= 0.0:
		_draw_pips(x, y - h - 24.0, _enemy_hp_shown[i], _tuning.enemy_hp)
		if _enemy_alert[i] > 0.0:
			var ya: float = y - h - 56.0 - (1.0 - _enemy_alert[i]) * 6.0
			var mark := Color(1, 0.9, 0.3, minf(_enemy_alert[i] * 2.0, 1.0))
			draw_rect(Rect2(x - 3.0, ya, 6.0, 14.0), mark)
			draw_rect(Rect2(x - 3.0, ya + 18.0, 6.0, 6.0), mark)


func _draw_pips(cx: float, y: float, hp: int, max_hp: int) -> void:
	var gap: float = 14.0
	var x0: float = cx - gap * float(max_hp - 1) * 0.5
	for k: int in max_hp:
		var c := Color(1.0, 0.35, 0.4) if k < hp else Color(0.3, 0.2, 0.3)
		draw_circle(Vector2(x0 + gap * k, y), 4.5, c)


func _draw_hero() -> void:
	var hop: float = 0.0
	if _move_t < 1.0:
		hop = sin(_move_t * PI) * hop_height
	var x: float = _sx(_hero_x) + sin(_hero_lunge * PI) * lunge_distance
	var y: float = GROUND_Y - hop
	var body: Color = COL_HERO.lerp(Color(1.0, 0.2, 0.2), _hero_flash)
	draw_rect(Rect2(x - 15.0, y - 46.0, 30.0, 46.0), body)
	draw_rect(Rect2(x - 15.0, y - 6.0, 30.0, 6.0), body.darkened(0.25))
	draw_rect(Rect2(x + 1.0, y - 36.0, 16.0, 9.0), Color(0.05, 0.1, 0.2))
	draw_rect(Rect2(x + 9.0, y - 34.0, 6.0, 5.0), Color.WHITE)
	if _shield_t > 0.0:
		var a: float = minf(_shield_t * 2.0, 1.0)
		var r: float = 44.0 + (1.0 - _shield_t) * 8.0
		draw_arc(Vector2(x + 6.0, y - 26.0), r, -PI * 0.38, PI * 0.38, 16, Color(COL_SHIELD, a), 7.0)


func _draw_progress() -> void:
	var x0: float = 60.0
	var w: float = SCREEN_W - 120.0
	var y: float = 532.0
	var total: float = float(_tuning.path_length)
	draw_rect(Rect2(x0, y - 2.0, w, 4.0), Color(0.25, 0.22, 0.38))
	var frac: float = clampf(float(_state.step) / total, 0.0, 1.0)
	draw_rect(Rect2(x0, y - 2.0, w * frac, 4.0), COL_HERO)
	for i: int in _tuning.enemy_steps.size():
		var mx: float = x0 + w * float(_tuning.enemy_steps[i]) / total
		if _enemy_gone[i]:
			draw_rect(Rect2(mx - 2.0, y - 4.0, 4.0, 8.0), Color(0.4, 0.2, 0.25))
		else:
			draw_rect(Rect2(mx - 3.0, y - 6.0, 6.0, 12.0), COL_ENEMY)
	draw_rect(Rect2(x0 + w - 3.0, y - 7.0, 6.0, 14.0), COL_FLAG)
	draw_circle(Vector2(x0 + w * frac, y), 5.0, Color.WHITE)


func _nearest_enemy() -> int:
	if _state == null:
		return -1
	if _state.active_enemy >= 0:
		return _state.active_enemy
	var best: int = -1
	for i: int in _enemy_gone.size():
		if _enemy_gone[i] or _enemy_dying[i] > 0.0:
			continue
		if best < 0 or absi(_tuning.enemy_steps[i] - _state.step) < absi(_tuning.enemy_steps[best] - _state.step):
			best = i
	return best


func _valid_enemy(enemy: int) -> bool:
	return _ready_to_draw and enemy >= 0 and enemy < _enemy_gone.size()


func _filled_float(n: int) -> Array[float]:
	var a: Array[float] = []
	a.resize(n)
	a.fill(0.0)
	return a
