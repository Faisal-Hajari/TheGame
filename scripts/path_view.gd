class_name PathView
extends Node2D
## Bottom strip (y 520..720): a drummer critter walks a storybook road, meets grumpy horned beasts, reaches the banner.
## Purely cosmetic: driven by RunState signals through the on_* handlers, never changes state.
## All art is drawn in code with the shared Toon helpers (docs/art-direction.md).

const BAND_TOP: float = 520.0
const BAND_BOTTOM: float = 720.0
const SCREEN_W: float = 1280.0
const GROUND_Y: float = 660.0
const STEP_TIME: float = 0.15
const LAND_TIME: float = 0.16
const ENEMY_HOP_TIME: float = 0.28
const DEFEAT_TIME: float = 0.4
const CELL_W: float = 44.0

const COL_PATH_SHADE := Color("5a4260")
const COL_PATH := Color("6d5373")
const COL_BROWN := Color("7a5a48")
const COL_BEAST_B := Color("a8447e")
const COL_HURT := Color("ff6a6a")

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
@export var lunge_distance: float = 18.0
## Squash on each beat (0 = none, 0.1 = bouncy).
@export var beat_squash: float = 0.07
## Peak height of an enemy waddle hop (px).
@export var enemy_hop_height: float = 10.0
## Hero/enemy scale factors.
@export var hero_scale: float = 1.2
@export var enemy_scale: float = 1.2
## Screen distance (px) kept between the hero and an adjacent enemy, so a fight never stacks them.
## Road steps are only step_px apart; enemies closer than `fight_gap_steps` are eased outward to make room.
@export var fight_gap: float = 124.0
@export var fight_gap_steps: float = 4.0
## How far an enemy lunges when it hits the hero (px); it should touch, not cover.
@export var enemy_lunge_distance: float = 30.0
## Banner post stands this far past the last step so the hero does not hide it.
@export var goal_offset: float = 84.0

var _state: RunState
var _tuning: BeatTuning
var _ready_to_draw: bool = false

var _time: float = 0.0
var _beat: float = 0.0
var _hero_x: float = 0.0
var _move_from: float = 0.0
var _move_to: float = 0.0
var _move_t: float = 1.0
var _land: float = 0.0
var _cam: float = 0.0
var _hero_flash: float = 0.0
var _hero_hurt_t: float = 0.0
var _hero_lunge: float = 0.0
var _shield_t: float = 0.0
var _shake: float = 0.0
var _shake_off: Vector2 = Vector2.ZERO
var _won_pulse: float = 0.0
## Mood overlays mirroring StageBackground so the tint and flashes cross the whole screen.
var _fight_t: float = 0.0
var _flash_t: float = 0.0
var _flash_col: Color = Color.WHITE

## Displayed world x (px) of each enemy and its hop between steps.
var _enemy_x: Array[float] = []
var _enemy_from: Array[float] = []
var _enemy_to: Array[float] = []
var _enemy_hop_t: Array[float] = []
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
	_land = 0.0
	_cam = _hero_x
	_hero_flash = 0.0
	_hero_hurt_t = 0.0
	_hero_lunge = 0.0
	_shield_t = 0.0
	_shake = 0.0
	_won_pulse = 0.0
	_fight_t = 0.0
	_flash_t = 0.0
	_shake_off = Vector2.ZERO
	var n: int = tuning.enemy_steps.size()
	_enemy_x.clear()
	_enemy_from = _filled_float(n)
	_enemy_to = _filled_float(n)
	_enemy_hop_t = _filled_float(n)
	_enemy_flash = _filled_float(n)
	_enemy_wiggle = _filled_float(n)
	_enemy_alert = _filled_float(n)
	_enemy_lunge = _filled_float(n)
	_enemy_dying = _filled_float(n)
	_enemy_hp_shown.clear()
	_enemy_gone.clear()
	for i: int in n:
		var px: float = float(state.enemy_pos[i]) * tuning.step_px
		_enemy_x.append(px)
		_enemy_from[i] = px
		_enemy_to[i] = px
		_enemy_hop_t[i] = 1.0
		_enemy_hp_shown.append(state.enemy_hp[i])
		_enemy_gone.append(not state.is_enemy_alive(i))
	queue_redraw()


## Called every frame with the song clock; drives the beat bob.
func set_song_time(now: float, bpm: float) -> void:
	_beat = fposmod(now * bpm / 60.0, 1.0)


func on_stepped(step: int) -> void:
	if not _ready_to_draw:
		return
	_move_from = _hero_x
	_move_to = float(step) * _tuning.step_px
	_move_t = 0.0
	if step >= _tuning.path_length:
		_won_pulse = 1.0


func on_enemy_moved(enemy: int, pos: int) -> void:
	if not _valid_enemy(enemy):
		return
	_enemy_from[enemy] = _enemy_x[enemy]
	_enemy_to[enemy] = float(pos) * _tuning.step_px
	_enemy_hop_t[enemy] = 0.0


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
	_flash_col = Toon.CANDLE
	_flash_t = 0.35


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
	_hero_hurt_t = 1.0
	_shake = 1.0
	_flash_col = Toon.RED
	_flash_t = 0.8
	var e: int = _nearest_enemy()
	if e >= 0:
		_enemy_lunge[e] = 1.0


func on_blocked() -> void:
	if not _ready_to_draw:
		return
	_shield_t = 1.0


func _process(delta: float) -> void:
	if not _ready_to_draw:
		return
	_time += delta
	if _move_t < 1.0:
		_move_t = minf(_move_t + delta / STEP_TIME, 1.0)
		var e: float = 1.0 - pow(1.0 - _move_t, 3.0)
		_hero_x = lerpf(_move_from, _move_to, e)
		if _move_t >= 1.0:
			_land = 1.0
	_cam = lerpf(_cam, _hero_x, 1.0 - exp(-camera_follow * delta))
	_land = maxf(_land - delta / LAND_TIME, 0.0)
	_hero_flash = maxf(_hero_flash - delta / 0.3, 0.0)
	_hero_hurt_t = maxf(_hero_hurt_t - delta / 0.4, 0.0)
	_hero_lunge = maxf(_hero_lunge - delta / 0.26, 0.0)
	_shield_t = maxf(_shield_t - delta / 0.4, 0.0)
	_shake = maxf(_shake - delta / 0.3, 0.0)
	_won_pulse = maxf(_won_pulse - delta / 1.0, 0.0)
	_fight_t = move_toward(_fight_t, 1.0 if _state.active_enemy >= 0 else 0.0, delta / 0.5)
	_flash_t = maxf(_flash_t - delta / 0.25, 0.0)
	_shake_off = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake_strength * _shake * _shake
	for i: int in _enemy_flash.size():
		if _enemy_hop_t[i] < 1.0:
			_enemy_hop_t[i] = minf(_enemy_hop_t[i] + delta / ENEMY_HOP_TIME, 1.0)
			var eh: float = 1.0 - pow(1.0 - _enemy_hop_t[i], 2.0)
			_enemy_x[i] = lerpf(_enemy_from[i], _enemy_to[i], eh)
		_enemy_flash[i] = maxf(_enemy_flash[i] - delta / 0.2, 0.0)
		_enemy_wiggle[i] = maxf(_enemy_wiggle[i] - delta / 0.35, 0.0)
		_enemy_alert[i] = maxf(_enemy_alert[i] - delta / 0.6, 0.0)
		_enemy_lunge[i] = maxf(_enemy_lunge[i] - delta / 0.28, 0.0)
		if _enemy_dying[i] > 0.0 and not _enemy_gone[i]:
			_enemy_dying[i] += delta
			if _enemy_dying[i] >= DEFEAT_TIME:
				_enemy_gone[i] = true
	queue_redraw()


func _draw() -> void:
	if not _ready_to_draw:
		return
	# Same ground colour as the stage above, so the road strip is the front of the same clearing.
	draw_rect(Rect2(0, BAND_TOP, SCREEN_W, BAND_BOTTOM - BAND_TOP), Toon.VERGE)
	draw_set_transform(_shake_off)
	_draw_far_bushes()
	_draw_path()
	_draw_props()
	_draw_goal()
	for i: int in _enemy_gone.size():
		if not _enemy_gone[i]:
			_draw_enemy(i)
	# The hero is the star: always in front.
	_draw_hero()
	draw_set_transform(Vector2.ZERO)
	_draw_mood()
	_draw_progress()


func _draw_mood() -> void:
	var y0: float = BAND_TOP
	var y1: float = BAND_BOTTOM
	var beat_pulse: float = exp(-_beat * 4.5)
	Toon.draw_side_vignette(self, y0, y1, Color(Toon.CANDLE, 0.05 * beat_pulse), 300.0, SCREEN_W)
	if _fight_t > 0.0:
		draw_rect(Rect2(0, y0, SCREEN_W, y1 - y0), Color(Toon.FIGHT_TINT, 0.06 * _fight_t))
		Toon.draw_side_vignette(self, y0, y1, Color(Toon.FIGHT_TINT, 0.22 * _fight_t), 260.0, SCREEN_W)
	if _flash_t > 0.0:
		Toon.draw_side_vignette(self, y0, y1, Color(_flash_col, 0.6 * _flash_t * _flash_t), 280.0, SCREEN_W)


# ---------------------------------------------------------------- world helpers

func _sx(world_x: float) -> float:
	return world_x - _cam + hero_screen_x


func _world_left() -> float:
	return _cam - hero_screen_x


## World x an enemy is drawn at: its road position, eased away from the hero when close so the
## two never overlap (adjacent steps are closer together than the characters are wide).
func _enemy_draw_x(i: int) -> float:
	var step_px: float = _tuning.step_px
	var d: float = _enemy_x[i] - _hero_x
	var extra: float = maxf(fight_gap - step_px, 0.0)
	var span: float = maxf(step_px * (fight_gap_steps - 1.0), 1.0)
	var k: float = clampf(1.0 - (d - step_px) / span, 0.0, 1.0)
	return _enemy_x[i] + extra * k


static func _h(n: int) -> float:
	return fposmod(sin(float(n) * 12.9898 + 78.233) * 43758.5453, 1.0)


static func _path_top(wx: float) -> float:
	return 622.0 + sin(wx * 0.011) * 5.0 + sin(wx * 0.027 + 1.3) * 3.0


static func _path_bottom(wx: float) -> float:
	return 702.0 + sin(wx * 0.013 + 2.0) * 4.0 + sin(wx * 0.031) * 2.0


# ---------------------------------------------------------------- background

func _draw_far_bushes() -> void:
	var par: float = _cam * 0.7
	var spacing: float = 210.0
	var first: int = int(floorf((par - hero_screen_x - 120.0) / spacing))
	var count: int = int(SCREEN_W / spacing) + 3
	for k: int in count:
		var c: int = first + k
		var x: float = float(c) * spacing - par + hero_screen_x + _h(c * 5 + 1) * 90.0
		var w: float = 30.0 + _h(c * 5 + 2) * 16.0
		var y: float = 584.0 + _h(c * 5 + 3) * 10.0
		if _h(c * 5 + 4) < 0.4:
			_draw_candle(Vector2(x + w * 1.35, y + 2.0), 1.5)
		_draw_bush(Vector2(x, y), w, c)


## Mossy three-lobed bush, same construction as the stage scenery bushes.
func _draw_bush(base: Vector2, w: float, seed_i: int) -> void:
	var col: Color = Toon.MOSS.lerp(Toon.PLUM_DARK, 0.4)
	var lobes: Array[Vector2] = [Vector2(-w * 0.62, -w * 0.36), Vector2(w * 0.62, -w * 0.32), Vector2(0, -w * 0.7)]
	for k: int in 3:
		var r := Vector2(w * (0.72 + _h(seed_i * 3 + k) * 0.16), w * (0.52 + _h(seed_i * 7 + k) * 0.12))
		var c: Vector2 = base + lobes[k]
		Toon.draw_blob(self, c, r, Toon.shade(col, 0.3), Toon.OUTLINE_PROP, 2.0, seed_i + k)
		Toon.draw_blob(self, c + Vector2(-r.x * 0.1, -r.y * 0.12), r * Vector2(0.82, 0.8), col, 0.0, 2.0, seed_i + k)


func _draw_candle(base: Vector2, s: float) -> void:
	var flick: float = sin(_time * 9.0 + base.x * 0.1) * 0.6
	Toon.draw_glow(self, base + Vector2(0, -16.0 * s), 34.0 * s, Color(Toon.CANDLE, 0.6))
	var wax := PackedVector2Array([base + Vector2(-3.5, 1.0) * s, base + Vector2(-3.5, -11.0) * s,
		base + Vector2(3.5, -11.0) * s, base + Vector2(3.5, 1.0) * s])
	Toon.draw_shape(self, wax, Toon.CREAM.lerp(Toon.PLUM_LIGHT, 0.15), Toon.OUTLINE_PROP)
	var flame := PackedVector2Array([
		base + Vector2(-3.4, -12.0) * s, base + Vector2(-2.0, -18.0) * s, base + Vector2(flick, -23.0) * s,
		base + Vector2(2.2, -17.0) * s, base + Vector2(3.4, -12.0) * s, base + Vector2(0, -10.5) * s])
	Toon.draw_shape(self, flame, Toon.CANDLE, 2.5)


func _draw_path() -> void:
	var x0: float = floorf(_world_left() / 32.0) * 32.0 - 64.0
	var n: int = int((SCREEN_W + 200.0) / 32.0) + 2
	var top := PackedVector2Array()
	var bot := PackedVector2Array()
	var inner := PackedVector2Array()
	for k: int in n:
		var wx: float = x0 + float(k) * 32.0
		var sx: float = _sx(wx)
		top.append(Vector2(sx, _path_top(wx)))
		bot.append(Vector2(sx, _path_bottom(wx)))
		inner.append(Vector2(sx, _path_bottom(wx) - 11.0))
	var poly := top.duplicate()
	var rev := bot.duplicate()
	rev.reverse()
	poly.append_array(rev)
	draw_colored_polygon(poly, COL_PATH_SHADE)
	var poly2 := top.duplicate()
	var rev2 := inner.duplicate()
	rev2.reverse()
	poly2.append_array(rev2)
	draw_colored_polygon(poly2, COL_PATH)
	draw_polyline(top, Toon.INK, Toon.OUTLINE_PROP, true)
	draw_polyline(bot, Toon.INK, Toon.OUTLINE_PROP, true)
	# stepping stones mark each road step
	var px: float = _tuning.step_px
	var first: int = maxi(0, int(floorf(_world_left() / px)) - 1)
	var last: int = mini(_tuning.path_length, int(ceilf((_world_left() + SCREEN_W) / px)) + 1)
	for s: int in range(first, last + 1):
		var major: bool = s % 5 == 0
		var c := Vector2(_sx(float(s) * px), GROUND_Y + 22.0)
		var r := Vector2(15.0, 5.5) if major else Vector2(9.0, 3.5)
		Toon.draw_blob(self, c, r, Toon.PLUM_LIGHT, 2.0)


func _draw_props() -> void:
	var left: float = _world_left()
	var first: int = int(floorf(left / CELL_W)) - 1
	var count: int = int((SCREEN_W + 120.0) / CELL_W) + 2
	for k: int in count:
		var c: int = first + k
		var wx: float = float(c) * CELL_W + _h(c * 3 + 1) * 34.0
		var x: float = _sx(wx)
		# verge above the path
		var r0: float = _h(c * 3 + 2)
		var y: float = 546.0 + _h(c * 3 + 3) * 52.0
		_draw_prop(r0, Vector2(x, y), c)
		# verge below the path
		var r1: float = _h(c * 7 + 5)
		_draw_prop(r1 * 0.8, Vector2(x + 18.0, _path_bottom(wx) + 8.0 + _h(c * 5 + 9) * 6.0), c + 50)
		# pebbles on the path
		if _h(c * 11 + 2) < 0.3:
			var py: float = _path_top(wx) + 12.0 + _h(c * 13 + 4) * 52.0
			Toon.draw_blob(self, Vector2(x, py), Vector2(4.0 + _h(c) * 3.0, 2.5), Toon.shade(COL_PATH, 0.3), 0.0)


func _draw_prop(r: float, p: Vector2, seed_i: int) -> void:
	if r < 0.28:
		_draw_tuft(p)
	elif r < 0.43:
		_draw_flower(p, seed_i)
	elif r < 0.60:
		_draw_stone(p, seed_i)
	elif r < 0.72:
		_draw_swirl(p)


func _draw_tuft(p: Vector2) -> void:
	for k: int in 3:
		var off: float = float(k - 1) * 4.5
		var tip := Vector2(p.x + off * 1.7, p.y - 11.0 + absf(off) * 0.6)
		var blade := PackedVector2Array([Vector2(p.x + off - 3.0, p.y), tip, Vector2(p.x + off + 3.0, p.y)])
		Toon.draw_shape(self, blade, Toon.MOSS if k != 1 else Toon.highlight(Toon.MOSS, 0.2), 2.0)


func _draw_flower(p: Vector2, seed_i: int) -> void:
	var petal: Color = [Toon.CREAM, Toon.RED, Toon.SKY_BLUE, Toon.CANDLE][seed_i % 4]
	var head := p + Vector2(0, -12.0)
	draw_line(p, head, Toon.INK, 3.0)
	draw_line(p, head, Toon.MOSS, 1.5)
	for k: int in 5:
		var a: float = TAU * k / 5.0 + 0.4
		draw_circle(head + Vector2.from_angle(a) * 3.6, 4.4, Toon.INK)
	for k: int in 5:
		var a: float = TAU * k / 5.0 + 0.4
		draw_circle(head + Vector2.from_angle(a) * 3.6, 3.0, petal)
	draw_circle(head, 2.6, Toon.CANDLE if petal != Toon.CANDLE else Toon.RED)


func _draw_stone(p: Vector2, seed_i: int) -> void:
	var rx: float = 7.0 + _h(seed_i) * 6.0
	var ry: float = 4.5 + _h(seed_i + 1) * 3.0
	Toon.draw_blob(self, p, Vector2(rx, ry), Toon.shade(Toon.PLUM_LIGHT, 0.2), 2.5, 1.0, seed_i)
	Toon.draw_blob(self, p + Vector2(-1.5, -1.5), Vector2(rx * 0.75, ry * 0.65), Toon.PLUM_LIGHT, 0.0)


func _draw_swirl(p: Vector2) -> void:
	var pts := PackedVector2Array()
	for k: int in 16:
		var a: float = float(k) * 0.55
		pts.append(p + Vector2(cos(a), sin(a)) * (1.0 + float(k) * 0.55))
	draw_polyline(pts, Color(Toon.PLUM_LIGHT, 0.7), 2.0, true)


# ---------------------------------------------------------------- goal banner

func _draw_goal() -> void:
	var wx: float = float(_tuning.path_length) * _tuning.step_px + goal_offset
	var x: float = _sx(wx)
	if x < -120.0 or x > SCREEN_W + 120.0:
		return
	var pulse: float = 1.0 + sin(_won_pulse * PI) * 0.12
	Toon.draw_shadow(self, Vector2(x, GROUND_Y + 2.0), 56.0)
	var top: float = GROUND_Y - 122.0
	# post
	var post := PackedVector2Array([
		Vector2(x - 5.0, GROUND_Y + 2.0), Vector2(x + 5.0, GROUND_Y + 2.0),
		Vector2(x + 4.0, top), Vector2(x - 4.0, top)])
	Toon.draw_shape(self, post, COL_BROWN, Toon.OUTLINE_PROP)
	# crossbar
	var bar := PackedVector2Array([
		Vector2(x - 8.0, top - 3.0), Vector2(x + 62.0, top - 3.0),
		Vector2(x + 62.0, top + 4.0), Vector2(x - 8.0, top + 4.0)])
	Toon.draw_shape(self, bar, Toon.shade(COL_BROWN, 0.1), Toon.OUTLINE_PROP)
	Toon.draw_blob(self, Vector2(x, top - 5.0), Vector2(7.0, 7.0), Toon.GOLD, Toon.OUTLINE_PROP)
	# banner cloth with a swallow tail, waving
	var w1: float = sin(_time * 3.0) * 3.0
	var w2: float = sin(_time * 3.0 + 1.2) * 4.0
	var bx: float = x + 6.0
	var bw: float = 50.0 * pulse
	var bh: float = 62.0 * pulse
	var cloth := PackedVector2Array([
		Vector2(bx, top + 4.0), Vector2(bx + bw, top + 4.0 + w1 * 0.3),
		Vector2(bx + bw + w1, top + 4.0 + bh), Vector2(bx + bw * 0.5, top + bh - 12.0 + w2),
		Vector2(bx + w1 * 0.5, top + 4.0 + bh)])
	Toon.draw_shape(self, cloth, Toon.RED, Toon.OUTLINE_PROP)
	var edge := PackedVector2Array([
		Vector2(bx, top + 4.0), Vector2(bx + bw, top + 4.0 + w1 * 0.3),
		Vector2(bx + bw, top + 16.0), Vector2(bx, top + 16.0)])
	Toon.draw_shape(self, edge, Toon.shade(Toon.RED, 0.3), 0.0)
	draw_polyline(PackedVector2Array([edge[3], edge[2]]), Toon.INK, 2.0)
	_draw_star(Vector2(bx + bw * 0.5, top + 34.0 * pulse), 10.0 * pulse)
	# lantern on the post
	var lp := Vector2(x - 24.0, top + 34.0 + sin(_time * 2.0) * 1.5)
	draw_line(Vector2(x - 24.0, top + 4.0), lp + Vector2(0, -10.0), Toon.INK, 2.0)
	draw_line(Vector2(x - 24.0, top + 4.0), Vector2(x, top + 4.0), Toon.INK, 2.0)
	Toon.draw_glow(self, lp, 46.0, Color(Toon.CANDLE, 0.9))
	Toon.draw_blob(self, lp, Vector2(8.0, 10.0), Toon.CANDLE, 3.0)
	Toon.draw_blob(self, lp + Vector2(-1.5, -2.0), Vector2(4.0, 5.0), Toon.highlight(Toon.CANDLE, 0.6), 0.0)
	draw_line(lp + Vector2(-6.0, -6.0), lp + Vector2(6.0, -6.0), Toon.INK, 2.0)


func _draw_star(c: Vector2, r: float) -> void:
	var pts := PackedVector2Array()
	for k: int in 10:
		var rr: float = r if k % 2 == 0 else r * 0.45
		var a: float = -PI * 0.5 + TAU * float(k) / 10.0
		pts.append(c + Vector2.from_angle(a) * rr)
	Toon.draw_shape(self, pts, Toon.GOLD, 2.5)


# ---------------------------------------------------------------- hero

func _draw_hero() -> void:
	var beat_pulse: float = pow(1.0 - _beat, 3.0)
	var sy: float = 1.0 - beat_squash * beat_pulse
	var sxs: float = 1.0 + beat_squash * 0.6 * beat_pulse
	var hop: float = 0.0
	if _move_t < 1.0:
		hop = sin(_move_t * PI) * hop_height
		var st: float = 0.14 * sin(_move_t * PI)
		sy *= 1.0 + st
		sxs *= 1.0 - st * 0.7
	if _land > 0.0:
		sy *= 1.0 - 0.16 * _land
		sxs *= 1.0 + 0.12 * _land
	var hurt: float = sin(_hero_hurt_t * PI)
	sy *= 1.0 - 0.18 * hurt
	sxs *= 1.0 + 0.2 * hurt
	var swing: float = sin(_hero_lunge * PI)
	var x: float = _sx(_hero_x) + swing * lunge_distance - hurt * 16.0 + _shake_off.x
	var y: float = GROUND_Y - hop + _shake_off.y
	Toon.draw_shadow(self, Vector2(_sx(_hero_x) + _shake_off.x, GROUND_Y + 4.0), (66.0 - hop) * hero_scale)
	draw_set_transform(Vector2(x, y), swing * 0.2 - hurt * 0.12, Vector2(sxs, sy) * hero_scale)
	var base: Color = Toon.CREAM.lerp(COL_HURT, _hero_flash * 0.8)
	var dark: Color = Toon.shade(base, 0.28)
	var blue: Color = Toon.SKY_BLUE.lerp(COL_HURT, _hero_flash * 0.6)
	var blue_dark: Color = Toon.shade(blue, 0.3)
	# tail fluff and feet
	Toon.draw_blob(self, Vector2(-30.0, -22.0), Vector2(10.0, 9.0), blue, Toon.OUTLINE_CHARACTER)
	var step_k: float = sin(_move_t * PI) * 4.0
	Toon.draw_blob(self, Vector2(-12.0, -3.0 - step_k), Vector2(11.0, 6.5), blue_dark, Toon.OUTLINE_CHARACTER)
	Toon.draw_blob(self, Vector2(14.0, -3.0 + step_k * 0.3), Vector2(11.0, 6.5), blue_dark, Toon.OUTLINE_CHARACTER)
	# ears
	for ear: Vector2 in [Vector2(-12.0, -57.0), Vector2(14.0, -58.0)]:
		Toon.draw_blob(self, ear, Vector2(8.5, 12.0), dark, Toon.OUTLINE_CHARACTER)
		Toon.draw_blob(self, ear + Vector2(0, 2.0), Vector2(4.0, 6.5), blue, 0.0)
	# back arm and stick
	_draw_stick(Vector2(-22.0, -26.0), -1.9 + 1.1 * beat_pulse, dark, 0.0)
	# body
	Toon.draw_blob(self, Vector2(0, -30.0), Vector2(31.0, 28.0), dark, Toon.OUTLINE_CHARACTER, 1.6, 2)
	Toon.draw_blob(self, Vector2(-3.0, -33.0), Vector2(26.5, 23.5), base, 0.0, 1.2, 2)
	# blue tuft on head
	for k: int in 3:
		var tp := Vector2(-2.0 + float(k) * 7.0, -58.0 - float(absi(k - 1)) * -2.0)
		Toon.draw_blob(self, tp, Vector2(4.5, 6.0), blue, 3.0)
	# face
	var blink: bool = fposmod(_time, 3.3) < 0.1 or hurt > 0.4
	Toon.draw_eye(self, Vector2(2.0, -37.0), 7.5, Vector2(0.7, 0.15), blink)
	Toon.draw_eye(self, Vector2(20.0, -37.0), 7.5, Vector2(0.7, 0.15), blink)
	draw_circle(Vector2(-6.0, -26.0), 4.0, Color(Toon.RED, 0.35))
	draw_circle(Vector2(27.0, -26.0), 3.5, Color(Toon.RED, 0.35))
	var mouth := PackedVector2Array()
	for k: int in 7:
		var a: float = PI * float(k) / 6.0
		mouth.append(Vector2(11.0, -28.0) + Vector2(-cos(a) * 3.5, sin(a) * 2.5 * (1.0 + swing)))
	draw_polyline(mouth, Toon.INK, 2.2, true)
	# drum on the belly
	_draw_drum(Vector2(4.0, -14.0), blue, swing)
	# front arm and stick
	_draw_stick(Vector2(24.0, -26.0), -1.1 + 2.1 * swing, base, swing)
	draw_set_transform(_shake_off)
	if _shield_t > 0.0:
		_draw_shield(Vector2(_sx(_hero_x) + 6.0, GROUND_Y - 34.0 * hero_scale))


func _draw_drum(c: Vector2, strap: Color, hit: float) -> void:
	var w: float = 15.0
	var body := PackedVector2Array([
		c + Vector2(-w, -4.0), c + Vector2(w, -4.0), c + Vector2(w - 1.0, 8.0),
		c + Vector2(0, 11.0), c + Vector2(-w + 1.0, 8.0)])
	Toon.draw_shape(self, body, Toon.shade(Toon.RED, 0.15), 3.5)
	var lit := PackedVector2Array([
		c + Vector2(-w + 3.0, -2.0), c + Vector2(w - 5.0, -2.0), c + Vector2(w - 6.0, 5.0),
		c + Vector2(-w + 4.0, 5.0)])
	draw_colored_polygon(lit, Toon.RED)
	Toon.draw_blob(self, c + Vector2(0, -4.0), Vector2(w, 5.0 - hit * 1.5), Toon.CREAM, 3.0)
	draw_line(c + Vector2(-8.0, -1.0), c + Vector2(-3.0, 9.0), strap, 2.0)
	draw_line(c + Vector2(8.0, -1.0), c + Vector2(3.0, 9.0), strap, 2.0)


func _draw_stick(shoulder: Vector2, ang: float, arm_color: Color, glow: float) -> void:
	var tip: Vector2 = shoulder + Vector2.from_angle(ang) * 24.0
	draw_line(shoulder, tip, Toon.INK, 6.0)
	draw_line(shoulder, tip, Toon.CANDLE.lerp(Toon.CREAM, 0.3), 2.5)
	draw_circle(tip, 4.5, Toon.INK)
	draw_circle(tip, 2.8, Toon.CANDLE if glow < 0.1 else Toon.CREAM)
	Toon.draw_blob(self, shoulder, Vector2(7.0, 6.5), arm_color, 3.0)


func _draw_shield(c: Vector2) -> void:
	var a: float = minf(_shield_t * 2.0, 1.0)
	var r: float = (50.0 + (1.0 - _shield_t) * 10.0) * hero_scale
	var glow := Color(Toon.GOLD, 0.25 * a)
	draw_circle(c, r * 0.95, glow)
	draw_arc(c, r, -PI * 0.42, PI * 0.42, 20, Color(Toon.INK, a), 12.0, true)
	draw_arc(c, r, -PI * 0.42, PI * 0.42, 20, Color(Toon.GOLD, a), 7.0, true)
	draw_arc(c, r - 2.0, -PI * 0.3, -PI * 0.1, 8, Color(Toon.highlight(Toon.GOLD, 0.6), a), 2.5, true)


# ---------------------------------------------------------------- enemies

func _draw_enemy(i: int) -> void:
	var wx: float = _enemy_x[i]
	var sx: float = _sx(_enemy_draw_x(i))
	if sx < -110.0 or sx > SCREEN_W + 110.0:
		return
	var step_px: float = _tuning.step_px
	var active: bool = _state.active_enemy == i
	var approaching: bool = _state.is_enemy_approaching(i)
	var moved: bool = wx < float(_tuning.enemy_steps[i]) * step_px - 1.0
	var moving: bool = _enemy_hop_t[i] < 1.0
	var dying_t: float = clampf(_enemy_dying[i] / DEFEAT_TIME, 0.0, 1.0)
	var dying: bool = _enemy_dying[i] > 0.0
	var awake: bool = approaching or active or moved or moving or _enemy_alert[i] > 0.0
	var asleep: bool = not awake and not dying
	var pulse: float = pow(1.0 - _beat, 3.0)
	var hop: float = 0.0
	var sy: float = 1.0
	var sxs: float = 1.0
	var rot: float = 0.0
	if asleep:
		var br: float = sin(_time * 1.7 + float(i) * 1.9)
		sy = 1.0 + br * 0.035
		sxs = 1.0 - br * 0.02
	else:
		if moving:
			hop = sin(_enemy_hop_t[i] * PI) * enemy_hop_height
			var st: float = 0.1 * sin(_enemy_hop_t[i] * PI)
			sy *= 1.0 + st
			sxs *= 1.0 - st
		if approaching or moving:
			rot = sin(_time * 11.0 + float(i)) * 0.09
		if active:
			sy *= 1.0 - 0.07 * pulse
			sxs *= 1.0 + 0.05 * pulse
	if _enemy_alert[i] > 0.0:
		hop += sin((1.0 - _enemy_alert[i]) * PI * 2.0) * 10.0 * _enemy_alert[i]
	var lunge: float = sin(_enemy_lunge[i] * PI)
	var shake_x: float = sin(_enemy_wiggle[i] * 20.0) * 6.0 * _enemy_wiggle[i]
	var x: float = sx - lunge * enemy_lunge_distance + shake_x + _shake_off.x
	var y: float = GROUND_Y + _shake_off.y
	rot -= lunge * 0.22
	var sc: float = enemy_scale
	if dying:
		var pop: float = 1.0 - maxf(dying_t - 0.4, 0.0) / 0.6
		pop *= 1.0 + 0.15 * sin(minf(dying_t / 0.4, 1.0) * PI * 0.5)
		sc *= maxf(pop, 0.0)
		rot += sin(dying_t * 20.0) * 0.1
	Toon.draw_shadow(self, Vector2(sx + _shake_off.x, GROUND_Y + 4.0), 78.0 * sc)
	if sc > 0.01:
		draw_set_transform(Vector2(x, y - hop), rot, Vector2(sxs, sy) * sc)
		_draw_beast_body(i, awake, dying, moving or approaching, lunge)
		draw_set_transform(_shake_off)
	if dying:
		_draw_smoke(Vector2(sx, y - 34.0 * enemy_scale), dying_t)
		return
	if asleep:
		_draw_zs(Vector2(sx + 26.0 * enemy_scale, y - 76.0 * enemy_scale), i)
	if active or (_enemy_hp_shown[i] < _tuning.enemy_hp and awake):
		_draw_pips(sx + _shake_off.x, y - 96.0 * enemy_scale - hop * 0.5, _enemy_hp_shown[i], _tuning.enemy_hp)
	if _enemy_alert[i] > 0.0:
		var a: float = minf(_enemy_alert[i] * 2.0, 1.0)
		var ya: float = y - 62.0 * enemy_scale - (1.0 - _enemy_alert[i]) * 8.0
		Toon.draw_text(self, Vector2(sx - 62.0 * enemy_scale, ya), "!", 36, Color(Toon.CANDLE, a))


func _draw_beast_body(i: int, awake: bool, dying: bool, walking: bool, lunge: float) -> void:
	var base: Color = Toon.RED if i % 2 == 0 else COL_BEAST_B
	base = base.lerp(Toon.CREAM, _enemy_flash[i] * 0.7)
	var dark: Color = Toon.shade(base, 0.32)
	var horn: Color = Toon.shade(Toon.CREAM, 0.12)
	var horn_dark: Color = Toon.shade(Toon.CREAM, 0.4)
	var wob: float = sin(_time * 11.0 + float(i)) if walking else 0.0
	# feet
	Toon.draw_blob(self, Vector2(-17.0, -4.0 - maxf(wob, 0.0) * 3.0), Vector2(12.0, 7.0), dark, Toon.OUTLINE_CHARACTER)
	Toon.draw_blob(self, Vector2(17.0, -4.0 - maxf(-wob, 0.0) * 3.0), Vector2(12.0, 7.0), dark, Toon.OUTLINE_CHARACTER)
	# horns
	var lh := PackedVector2Array([Vector2(-31.0, -56.0), Vector2(-10.0, -66.0), Vector2(-24.0, -84.0)])
	var rh := PackedVector2Array([Vector2(31.0, -56.0), Vector2(10.0, -66.0), Vector2(24.0, -84.0)])
	Toon.draw_shape(self, lh, horn, Toon.OUTLINE_CHARACTER)
	Toon.draw_shape(self, rh, horn_dark, Toon.OUTLINE_CHARACTER)
	# lumpy body
	Toon.draw_blob(self, Vector2(-30.0, -48.0), Vector2(10.0, 9.0), dark, Toon.OUTLINE_CHARACTER)
	Toon.draw_blob(self, Vector2(30.0, -42.0), Vector2(10.0, 11.0), dark, Toon.OUTLINE_CHARACTER)
	Toon.draw_blob(self, Vector2(0, -34.0), Vector2(37.0, 32.0), dark, Toon.OUTLINE_CHARACTER, 3.0, i + 1)
	Toon.draw_blob(self, Vector2(-4.0, -38.0), Vector2(31.0, 26.5), base, 0.0, 2.5, i + 1)
	Toon.draw_blob(self, Vector2(-31.0, -50.0), Vector2(7.0, 6.0), base, 0.0)
	# belly patch and warts
	Toon.draw_blob(self, Vector2(-2.0, -20.0), Vector2(14.0, 8.0), Toon.highlight(base, 0.3), 0.0)
	draw_circle(Vector2(18.0, -58.0), 2.5, dark)
	draw_circle(Vector2(-22.0, -24.0), 2.0, dark)
	# face
	if dying:
		for ex: float in [-12.0, 12.0]:
			var c := Vector2(ex, -40.0)
			draw_line(c + Vector2(-6, -6), c + Vector2(6, 6), Toon.INK, 4.0)
			draw_line(c + Vector2(-6, 6), c + Vector2(6, -6), Toon.INK, 4.0)
		draw_arc(Vector2(0, -22.0), 6.0, 0.2, PI - 0.2, 8, Toon.INK, 3.0, true)
		return
	if not awake:
		Toon.draw_eye(self, Vector2(-12.0, -41.0), 8.0, Vector2.ZERO, true)
		Toon.draw_eye(self, Vector2(12.0, -41.0), 8.0, Vector2.ZERO, true)
		Toon.draw_blob(self, Vector2(0, -26.0), Vector2(3.5, 3.0 + sin(_time * 1.7 + float(i) * 1.9) * 0.8), Toon.INK, 0.0)
		return
	var look := Vector2(-0.75, 0.25)
	Toon.draw_eye(self, Vector2(-12.0, -41.0), 7.5, look)
	Toon.draw_eye(self, Vector2(12.0, -41.0), 7.5, look)
	var open: float = 1.0 + lunge * 3.0
	# angry brows: outer ends high, inner ends low
	draw_line(Vector2(-23.0, -57.0), Vector2(-5.0, -49.0), Toon.INK, 5.5)
	draw_line(Vector2(23.0, -57.0), Vector2(5.0, -49.0), Toon.INK, 5.5)
	# grumpy mouth with two fangs
	var mouth := PackedVector2Array()
	for k: int in 9:
		var a: float = PI * float(k) / 8.0
		mouth.append(Vector2(-1.0, -15.0) + Vector2(cos(a) * 13.0, -sin(a) * 4.0 * open))
	draw_polyline(mouth, Toon.INK, 3.0, true)
	Toon.draw_shape(self, PackedVector2Array([Vector2(-13.0, -15.0), Vector2(-8.0, -17.0), Vector2(-10.0, -9.0)]), Toon.CREAM, 1.5)
	Toon.draw_shape(self, PackedVector2Array([Vector2(7.0, -17.0), Vector2(12.0, -15.0), Vector2(9.5, -9.0)]), Toon.CREAM, 1.5)


func _draw_zs(p: Vector2, i: int) -> void:
	for k: int in 2:
		var ph: float = fposmod(_time * 0.35 + float(k) * 0.5 + float(i) * 0.27, 1.0)
		var a: float = sin(ph * PI)
		var s: int = 14 + int(ph * 10.0)
		Toon.draw_text(self, p + Vector2(ph * 16.0, -ph * 24.0), "z", s, Color(Toon.CREAM, a))


func _draw_smoke(c: Vector2, t: float) -> void:
	for k: int in 6:
		var a: float = TAU * float(k) / 6.0 + 0.5
		var p: Vector2 = c + Vector2.from_angle(a) * (10.0 + t * 46.0) + Vector2(0, -t * 18.0)
		var r: float = 9.0 + sin(t * PI) * 9.0
		var al: float = 1.0 - t
		draw_circle(p, r + 2.5, Color(Toon.INK, al * 0.6))
		draw_circle(p, r, Color(Toon.highlight(Toon.PLUM_LIGHT, 0.5), al * 0.9))


func _draw_pips(cx: float, y: float, hp: int, max_hp: int) -> void:
	var gap: float = 16.0
	var x0: float = cx - gap * float(max_hp - 1) * 0.5
	for k: int in max_hp:
		var p := Vector2(x0 + gap * float(k), y)
		draw_circle(p, 7.0, Toon.INK)
		if k < hp:
			draw_circle(p, 4.6, Toon.RED)
			draw_circle(p + Vector2(-1.5, -1.5), 1.5, Toon.highlight(Toon.RED, 0.6))
		else:
			draw_circle(p, 4.6, Toon.PLUM_DARK)


# ---------------------------------------------------------------- progress bar

func _draw_progress() -> void:
	var x0: float = 60.0
	var w: float = SCREEN_W - 120.0
	var y: float = 531.0
	var total: float = maxf(float(_tuning.path_length), 1.0)
	var bar := Rect2(x0, y - 6.0, w, 12.0)
	draw_rect(Rect2(bar.position - Vector2(3, 3), bar.size + Vector2(6, 6)), Toon.INK)
	draw_rect(bar, Toon.PLUM_DARK)
	var frac: float = clampf(float(_state.step) / total, 0.0, 1.0)
	draw_rect(Rect2(x0, y - 6.0, w * frac, 12.0), Toon.SKY_BLUE)
	draw_rect(Rect2(x0, y - 6.0, w * frac, 4.0), Toon.highlight(Toon.SKY_BLUE, 0.4))
	for i: int in _enemy_gone.size():
		if _enemy_gone[i]:
			continue
		var pos: float = float(_state.enemy_pos[i])
		var mx: float = x0 + w * clampf(pos / total, 0.0, 1.0)
		Toon.draw_blob(self, Vector2(mx, y), Vector2(5.0, 6.0), Toon.RED, 2.5)
	var gx: float = x0 + w
	var gtop := Vector2(gx, y - 14.0)
	draw_line(gtop, Vector2(gx, y + 8.0), Toon.INK, 4.0)
	Toon.draw_shape(self, PackedVector2Array([gtop, gtop + Vector2(14.0, 4.0), gtop + Vector2(0, 9.0)]), Toon.GOLD, 2.5)
	Toon.draw_blob(self, Vector2(x0 + w * frac, y), Vector2(7.0, 7.5), Toon.CREAM, 3.0)


# ---------------------------------------------------------------- internals

func _nearest_enemy() -> int:
	if _state == null:
		return -1
	if _state.active_enemy >= 0:
		return _state.active_enemy
	var best: int = -1
	for i: int in _enemy_gone.size():
		if _enemy_gone[i] or _enemy_dying[i] > 0.0:
			continue
		if best < 0 or absf(_enemy_x[i] - _hero_x) < absf(_enemy_x[best] - _hero_x):
			best = i
	return best


func _valid_enemy(enemy: int) -> bool:
	return _ready_to_draw and enemy >= 0 and enemy < _enemy_gone.size()


func _filled_float(n: int) -> Array[float]:
	var a: Array[float] = []
	a.resize(n)
	a.fill(0.0)
	return a
