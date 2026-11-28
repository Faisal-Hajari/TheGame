class_name StageBackground
extends Node2D
## Parallax stage scenery behind the click targets (y 0..520, x 0..1280).
## Calm, dark centre; detail, candles and warmth live at the edges and bottom.
## All geometry is built once in _ready; _draw only draws. See docs/art-direction.md.

const STAGE_W: float = 1280.0
const STAGE_H: float = 520.0
const FAR_W: float = 1280.0
const MID_W: float = 1700.0
const NEAR_W: float = 2100.0

@export_group("Look")
@export var calm_strength: float = 0.5  ## darkening of the stage middle so targets pop
@export var beat_glow: float = 0.3  ## how much candle glow swells on a beat
@export var beat_light: float = 0.05  ## faint overall light swell on a beat
@export var beat_decay: float = 4.5  ## exp decay speed of the beat pulse
@export var fight_tint: Color = Color(0.75, 0.12, 0.16)
@export var fight_tint_strength: float = 0.12
@export var fight_fade_time: float = 0.5
@export var flash_time: float = 0.25
@export var far_scroll: float = 0.1
@export var mid_scroll: float = 0.3
@export var near_scroll: float = 0.6
@export var firefly_count: int = 10
@export var prop_seed: int = 7

var _now: float = 0.0
var _bpm: float = 100.0
var _scroll: float = 0.0
var _clock: float = 0.0
var _fight: bool = false
var _fight_t: float = 0.0
var _flash_col: Color = Color.WHITE
var _flash_t: float = 0.0

var _sky_bands: Array = []  # [PackedVector2Array, PackedColorArray]
var _stars: Array = []  # [Vector2, radius, phase]
var _hills_back: PackedVector2Array
var _hills_front: PackedVector2Array
var _far_trees: Array = []  # PackedVector2Array
var _mid_props: Array = []
var _near_props: Array = []
var _ground: PackedVector2Array
var _tufts: Array = []  # PackedVector2Array
var _flies: Array = []  # [Vector2 base, phase, speed]


func _ready() -> void:
	_build()
	set_process(true)


func set_song_time(now: float, bpm: float) -> void:
	_now = now
	_bpm = maxf(bpm, 1.0)


func set_scroll(px: float) -> void:
	_scroll = px


func set_fight(active: bool) -> void:
	_fight = active


func flash(color: Color, strength: float) -> void:
	_flash_col = color
	_flash_t = clampf(strength, 0.0, 1.0)


func _process(delta: float) -> void:
	_clock += delta
	_fight_t = move_toward(_fight_t, 1.0 if _fight else 0.0, delta / maxf(fight_fade_time, 0.01))
	_flash_t = maxf(0.0, _flash_t - delta / maxf(flash_time, 0.01))
	queue_redraw()


# ---------------------------------------------------------------- build

func _build() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = prop_seed
	_build_sky(rng)
	_build_far(rng)
	_build_props(rng)
	_build_ground(rng)
	_build_flies(rng)


func _build_sky(rng: RandomNumberGenerator) -> void:
	var stops: Array[float] = [0.0, 130.0, 260.0, 400.0, STAGE_H]
	var cols: Array[Color] = [
		Toon.NIGHT, Toon.NIGHT.lerp(Toon.PLUM_DARK, 0.55), Toon.PLUM_DARK,
		Toon.PLUM_DARK.lerp(Toon.PLUM, 0.3), Toon.PLUM_DARK.lerp(Toon.PLUM, 0.5)]
	for i: int in 4:
		var q := PackedVector2Array([Vector2(0, stops[i]), Vector2(STAGE_W, stops[i]),
			Vector2(STAGE_W, stops[i + 1]), Vector2(0, stops[i + 1])])
		_sky_bands.append([q, PackedColorArray([cols[i], cols[i], cols[i + 1], cols[i + 1]])])
	for i: int in 34:
		_stars.append([Vector2(rng.randf() * STAGE_W, rng.randf() * 230.0),
			rng.randf_range(0.8, 1.8), rng.randf() * TAU])


func _hill(x: float, amp: float, ph: float) -> float:
	# Integer harmonics of FAR_W so it tiles seamlessly.
	return amp * (0.6 * sin(TAU * x / FAR_W * 2.0 + ph) + 0.4 * sin(TAU * x / FAR_W * 5.0 + ph * 1.3))


func _hill_poly(base: float, amp: float, ph: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var x: float = 0.0
	while x <= FAR_W * 2.0 + 0.1:
		pts.append(Vector2(x, base + _hill(x, amp, ph)))
		x += 16.0
	pts.append(Vector2(FAR_W * 2.0, STAGE_H))
	pts.append(Vector2(0, STAGE_H))
	return pts


func _build_far(rng: RandomNumberGenerator) -> void:
	_hills_back = _hill_poly(375.0, 38.0, 0.6)
	_hills_front = _hill_poly(425.0, 30.0, 2.4)
	var x: float = 20.0
	while x < FAR_W:
		var h: float = rng.randf_range(46.0, 92.0)
		var w: float = rng.randf_range(20.0, 34.0)
		for k: int in 2:
			var bx: float = x + k * FAR_W
			var by: float = 425.0 + _hill(bx, 30.0, 2.4) + 4.0
			_far_trees.append(_pine(Vector2(bx, by), w, h, rng))
		x += rng.randf_range(34.0, 110.0)


func _pine(base: Vector2, w: float, h: float, rng: RandomNumberGenerator) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var tiers: int = 3
	pts.append(base + Vector2(-w * 0.5, 0))
	for t: int in tiers:
		var y0: float = -h * float(t) / tiers
		var tw: float = w * (1.0 - float(t) / (tiers + 0.6)) * 0.5
		pts.append(base + Vector2(-tw, y0 - h / tiers * 0.35 + rng.randf_range(-1.0, 1.0)))
		pts.append(base + Vector2(-tw * 0.55, y0 - h / tiers * 0.6))
	pts.append(base + Vector2(0, -h))
	for t: int in range(tiers - 1, -1, -1):
		var y0: float = -h * float(t) / tiers
		var tw: float = w * (1.0 - float(t) / (tiers + 0.6)) * 0.5
		pts.append(base + Vector2(tw * 0.55, y0 - h / tiers * 0.6))
		pts.append(base + Vector2(tw, y0 - h / tiers * 0.35 + rng.randf_range(-1.0, 1.0)))
	pts.append(base + Vector2(w * 0.5, 0))
	return pts


func _part(pts: PackedVector2Array, fill: Color, width: float = Toon.OUTLINE_PROP) -> Array:
	return [pts, fill, width]


func _blob_parts(c: Vector2, r: Vector2, fill: Color, rng: RandomNumberGenerator, wobble: float = 2.5) -> Array:
	# Shade-coloured blob with outline plus a lighter inner blob offset toward the top-left.
	var s: int = rng.randi_range(0, 99)
	return [
		_part(Toon.ellipse(c, r, 28, wobble, s), Toon.shade(fill, 0.3)),
		_part(Toon.ellipse(c + Vector2(-r.x * 0.1, -r.y * 0.12), r * Vector2(0.82, 0.8), 24, wobble, s), fill, 0.0)]


func _dome(c: Vector2, rx: float, ry: float, seg: int = 16) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i: int in seg + 1:
		var a: float = PI + PI * i / seg
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


func _quad_branch(a: Vector2, b: Vector2, wa: float, wb: float) -> PackedVector2Array:
	var d: Vector2 = (b - a).normalized()
	var n := Vector2(-d.y, d.x)
	return PackedVector2Array([a + n * wa * 0.5, b + n * wb * 0.5, b - n * wb * 0.5, a - n * wa * 0.5])


func _tree(rng: RandomNumberGenerator, kind: int) -> Array:
	var parts: Array = []
	var trunk_col: Color = Toon.PLUM.lerp(Toon.PLUM_DARK, 0.5)
	var h: float = rng.randf_range(150.0, 250.0)
	var w: float = rng.randf_range(22.0, 34.0)
	var lean: float = rng.randf_range(-14.0, 14.0)
	var trunk := PackedVector2Array([Vector2(-w * 0.75, 4), Vector2(-w * 0.32 + lean * 0.4, -h * 0.5),
		Vector2(-w * 0.22 + lean, -h), Vector2(w * 0.22 + lean, -h), Vector2(w * 0.32 + lean * 0.4, -h * 0.5),
		Vector2(w * 0.75, 4)])
	parts.append(_part(trunk, trunk_col))
	var top := Vector2(lean, -h)
	if kind == 0:  # round canopy with moss on top
		var cc: Color = Toon.PLUM.lerp(Toon.MOSS, 0.25)
		for o: Vector2 in [Vector2(-42, 14), Vector2(40, 18), Vector2(0, -22)]:
			parts.append_array(_blob_parts(top + o, Vector2(rng.randf_range(46, 58), rng.randf_range(38, 46)), cc, rng))
		parts.append_array(_blob_parts(top + Vector2(-6, -52), Vector2(30, 20), Toon.MOSS.lerp(Toon.PLUM, 0.2), rng))
	elif kind == 1:  # layered pine
		var pc: Color = Toon.MOSS.lerp(Toon.PLUM_DARK, 0.55)
		for t: int in 3:
			var ty: float = -h + 40.0 + t * 48.0
			var tw: float = 46.0 + t * 24.0
			var pts := PackedVector2Array([Vector2(lean, ty - 62), Vector2(lean + tw, ty + 6),
				Vector2(lean + tw * 0.4, ty - 4), Vector2(lean, ty + 14), Vector2(lean - tw * 0.4, ty - 4),
				Vector2(lean - tw, ty + 6)])
			parts.append(_part(pts, pc.lerp(Toon.MOSS, t * 0.1)))
	else:  # spooky bare tree with a hollow and moss patches
		var bc: Color = trunk_col
		parts.append(_part(_quad_branch(top + Vector2(0, h * 0.35), top + Vector2(-70, -30), 14, 5), bc))
		parts.append(_part(_quad_branch(top + Vector2(0, h * 0.2), top + Vector2(64, -44), 14, 5), bc))
		parts.append(_part(_quad_branch(top, top + Vector2(-14, -52), 12, 4), bc))
		parts.append(_part(_quad_branch(top + Vector2(-52, -14), top + Vector2(-92, -26), 6, 3), bc))
		parts.append(_part(Toon.ellipse(Vector2(lean * 0.4, -h * 0.4), Vector2(8, 13), 16), Toon.INK, 0.0))
		parts.append_array(_blob_parts(top + Vector2(-70, -30), Vector2(16, 10), Toon.MOSS, rng, 1.5))
		parts.append_array(_blob_parts(top + Vector2(64, -44), Vector2(14, 9), Toon.MOSS, rng, 1.5))
	return parts


func _mushroom(rng: RandomNumberGenerator, big: bool) -> Array:
	var s: float = rng.randf_range(1.5, 2.1) if big else rng.randf_range(0.9, 1.3)
	var parts: Array = []
	var stem := PackedVector2Array([Vector2(-7, 2), Vector2(-5, -18), Vector2(5, -18), Vector2(7, 2)])
	var st := PackedVector2Array()
	for p: Vector2 in stem:
		st.append(p * s)
	parts.append(_part(st, Toon.PLUM_LIGHT.lerp(Toon.CREAM, 0.4)))
	var caps: Array[Color] = [Toon.RED.lerp(Toon.PLUM_DARK, 0.45), Toon.PLUM_LIGHT, Toon.MOSS.lerp(Toon.CREAM, 0.15)]
	var cap_col: Color = caps[rng.randi_range(0, 2)]
	parts.append(_part(_dome(Vector2(0, -16.0 * s), 20.0 * s, 15.0 * s), Toon.shade(cap_col, 0.3)))
	parts.append(_part(_dome(Vector2(-2.0 * s, -15.0 * s), 15.0 * s, 10.0 * s), cap_col, 0.0))
	for d: Vector2 in [Vector2(-8, -24), Vector2(5, -27), Vector2(10, -20)]:
		parts.append(_part(Toon.ellipse(d * s, Vector2(2.4, 2.0) * s, 10), Toon.CREAM, 0.0))
	return parts


func _stone(rng: RandomNumberGenerator) -> Array:
	var r := Vector2(rng.randf_range(20, 38), rng.randf_range(14, 24))
	var parts: Array = _blob_parts(Vector2(0, -r.y * 0.6), r, Toon.PLUM_LIGHT.lerp(Toon.PLUM, 0.4), rng, 3.0)
	parts.append_array(_blob_parts(Vector2(r.x * 0.5, -r.y * 0.2), r * 0.45, Toon.MOSS.lerp(Toon.PLUM, 0.3), rng, 1.5))
	return parts


func _bush(rng: RandomNumberGenerator) -> Array:
	var parts: Array = []
	var c: Color = Toon.MOSS.lerp(Toon.PLUM_DARK, 0.4)
	for o: Vector2 in [Vector2(-24, -14), Vector2(24, -12), Vector2(0, -26)]:
		parts.append_array(_blob_parts(o, Vector2(rng.randf_range(24, 32), rng.randf_range(18, 24)), c, rng))
	return parts


func _candle_stand(rng: RandomNumberGenerator) -> Array:
	var parts: Array = []
	var wood: Color = Toon.PLUM.lerp(Toon.PLUM_DARK, 0.3)
	var h: float = rng.randf_range(30.0, 56.0)
	var stump := PackedVector2Array([Vector2(-24, 2), Vector2(-17, -h), Vector2(17, -h), Vector2(24, 2)])
	parts.append(_part(stump, wood))
	parts.append(_part(Toon.ellipse(Vector2(0, -h), Vector2(17, 5), 18), Toon.PLUM_LIGHT.lerp(wood, 0.4)))
	parts.append(_part(Toon.ellipse(Vector2(0, -h), Vector2(10, 2.6), 14), Toon.shade(wood, 0.3), 0.0))
	var ch: float = rng.randf_range(24.0, 40.0)
	var wax := PackedVector2Array([Vector2(-6, -h), Vector2(-6, -h - ch), Vector2(6, -h - ch), Vector2(6, -h)])
	parts.append(_part(wax, Toon.CREAM.lerp(Toon.PLUM_LIGHT, 0.15)))
	parts.append(_part(PackedVector2Array([Vector2(1, -h - ch), Vector2(1, -h - ch * 0.55), Vector2(4, -h - ch * 0.6),
		Vector2(5, -h - ch)]), Toon.shade(Toon.CREAM, 0.2), 0.0))
	parts.append_array(_blob_parts(Vector2(-22, -4), Vector2(10, 6), Toon.MOSS, rng, 1.0))
	return parts


func _top_of(parts: Array) -> float:
	var top: float = 0.0
	for p: Array in parts:
		for v: Vector2 in p[0]:
			top = minf(top, v.y)
	return top


func _add_prop(list: Array, x: float, y: float, parts: Array, has_flame: bool = false) -> void:
	var flame := Vector2.ZERO
	if has_flame:
		# Wax column top: stand is built so the highest point is the candle top.
		flame = Vector2(0.0, _top_of(parts) - 2.0)
	list.append({"x": x, "y": y, "parts": parts, "flame": flame, "lit": has_flame})


func _build_props(rng: RandomNumberGenerator) -> void:
	var x: float = 40.0
	var i: int = 0
	while x < MID_W - 90.0:
		var y: float = rng.randf_range(492.0, 512.0)
		if i % 4 == 3:
			_add_prop(_mid_props, x, y, _bush(rng))
		else:
			_add_prop(_mid_props, x, y, _tree(rng, rng.randi_range(0, 2)))
		x += rng.randf_range(150.0, 260.0)
		i += 1
	x = 60.0
	i = 0
	while x < NEAR_W - 100.0:
		var y: float = rng.randf_range(506.0, 520.0)
		match i % 5:
			0, 4:
				_add_prop(_near_props, x, y, _candle_stand(rng), true)
			1:
				_add_prop(_near_props, x, y, _mushroom(rng, rng.randf() < 0.5))
			2:
				_add_prop(_near_props, x, y, _stone(rng))
			_:
				_add_prop(_near_props, x, y, _bush(rng))
		x += rng.randf_range(140.0, 230.0)
		i += 1


func _ground_y(x: float) -> float:
	var a: float = TAU * x / NEAR_W
	return 508.0 + 4.0 * sin(a * 7.0) + 3.0 * sin(a * 13.0 + 1.0)


func _build_ground(rng: RandomNumberGenerator) -> void:
	_ground = PackedVector2Array()
	var x: float = 0.0
	while x <= NEAR_W * 2.0 + 0.1:
		_ground.append(Vector2(x, _ground_y(x)))
		x += 20.0
	_ground.append(Vector2(NEAR_W * 2.0, STAGE_H))
	_ground.append(Vector2(0, STAGE_H))
	var tx: float = 10.0
	while tx < NEAR_W:
		for k: int in 2:
			var bx: float = tx + k * NEAR_W
			var by: float = _ground_y(bx) + 2.0
			var h: float = rng.randf_range(9.0, 17.0)
			_tufts.append(PackedVector2Array([Vector2(bx - 6, by), Vector2(bx - 5, by - h * 0.8),
				Vector2(bx - 1, by - h * 0.45), Vector2(bx + 1, by - h), Vector2(bx + 4, by - h * 0.5),
				Vector2(bx + 7, by - h * 0.7), Vector2(bx + 6, by)]))
		tx += rng.randf_range(60.0, 130.0)


func _build_flies(rng: RandomNumberGenerator) -> void:
	for i: int in firefly_count:
		var fx: float = rng.randf_range(20.0, 260.0) if i % 2 == 0 else rng.randf_range(1020.0, 1260.0)
		_flies.append([Vector2(fx, rng.randf_range(150.0, 470.0)), rng.randf() * TAU, rng.randf_range(0.4, 0.9)])


# ---------------------------------------------------------------- draw

func _beat() -> float:
	var phase: float = fposmod(_now * _bpm / 60.0, 1.0)
	return exp(-phase * beat_decay)


func _draw() -> void:
	var beat: float = _beat()
	_draw_sky()
	_draw_far()
	_draw_props(_mid_props, MID_W, _scroll * mid_scroll, beat)
	_draw_near(beat)
	_draw_calm_overlay()
	_draw_flies()
	_draw_edge_mood(beat)


func _draw_sky() -> void:
	for b: Array in _sky_bands:
		draw_polygon(b[0], b[1])
	var off: float = _scroll * 0.03
	for s: Array in _stars:
		var p: Vector2 = s[0]
		var x: float = fposmod(p.x - off, STAGE_W)
		var tw: float = 0.5 + 0.5 * sin(_clock * 1.3 + s[2])
		draw_circle(Vector2(x, p.y), s[1], Color(Toon.CREAM, 0.15 + 0.25 * tw))
	var moon := Vector2(fposmod(930.0 - _scroll * 0.02, STAGE_W + 200.0) - 100.0, 96.0)
	Toon.draw_glow(self, moon, 110.0, Color(Toon.CREAM.lerp(Toon.PLUM_LIGHT, 0.4), 0.45), 7)
	draw_circle(moon, 30.0, Toon.CREAM.lerp(Toon.PLUM_LIGHT, 0.35))
	draw_circle(moon + Vector2(9, 5), 7.0, Color(Toon.PLUM_LIGHT, 0.35))
	draw_circle(moon + Vector2(-8, -9), 4.5, Color(Toon.PLUM_LIGHT, 0.3))


func _draw_far() -> void:
	var off: float = fposmod(_scroll * far_scroll, FAR_W)
	draw_set_transform(Vector2(-off * 0.6, 0), 0.0, Vector2.ONE)
	Toon.draw_shape(self, _hills_back, Toon.NIGHT.lerp(Toon.PLUM_DARK, 0.7), Toon.OUTLINE_FAR)
	draw_set_transform(Vector2(-off, 0), 0.0, Vector2.ONE)
	Toon.draw_shape(self, _hills_front, Toon.PLUM_DARK.lerp(Toon.NIGHT, 0.2), Toon.OUTLINE_FAR)
	for t: PackedVector2Array in _far_trees:
		Toon.draw_shape(self, t, Toon.PLUM_DARK.lerp(Toon.NIGHT, 0.55), Toon.OUTLINE_FAR)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_props(list: Array, tile_w: float, scroll_px: float, beat: float) -> void:
	var off: float = fposmod(scroll_px, tile_w)
	for k: int in 2:
		for pr: Dictionary in list:
			var sx: float = pr["x"] - off + k * tile_w
			if sx < -170.0 or sx > STAGE_W + 170.0:
				continue
			var pos := Vector2(sx, pr["y"])
			var sc: float = 1.35 if pr["lit"] else 1.0
			var lit: bool = pr["lit"]
			var flame: Vector2 = pr["flame"]
			if lit:
				_draw_candle_glow(pos + flame * sc, pr["x"], beat)
			draw_set_transform(pos, 0.0, Vector2(sc, sc))
			for part: Array in pr["parts"]:
				Toon.draw_shape(self, part[0], part[1], part[2])
			if lit:
				_draw_flame(flame, pr["x"])
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _flicker(seed_v: float) -> float:
	return 1.0 + 0.05 * sin(_clock * 7.3 + seed_v) + 0.035 * sin(_clock * 12.1 + seed_v * 2.3) \
		+ 0.03 * sin(_clock * 3.1 + seed_v * 0.7)


func _draw_candle_glow(p: Vector2, seed_v: float, beat: float) -> void:
	var f: float = _flicker(seed_v)
	var r: float = 130.0 * f * (1.0 + 0.6 * beat_glow * beat)
	Toon.draw_glow(self, p, r, Color(Toon.CANDLE, 0.55 + beat_glow * beat), 7)


func _draw_flame(at: Vector2, seed_v: float) -> void:
	var f: float = _flicker(seed_v)
	var sway: float = sin(_clock * 2.3 + seed_v) * 1.6
	var h: float = 17.0 * f
	var outer := PackedVector2Array([at + Vector2(-6.5, 0), at + Vector2(-7, -h * 0.35),
		at + Vector2(-3, -h * 0.7), at + Vector2(sway, -h - 3.0), at + Vector2(3.5, -h * 0.65),
		at + Vector2(7, -h * 0.3), at + Vector2(6.5, 0), at + Vector2(0, 3.0)])
	Toon.draw_shape(self, outer, Toon.CANDLE, 2.5)
	var inner := PackedVector2Array([at + Vector2(-3, -1), at + Vector2(-2.5, -h * 0.4), at + Vector2(sway * 0.5, -h * 0.65),
		at + Vector2(2.5, -h * 0.35), at + Vector2(3, -1), at + Vector2(0, 1.5)])
	draw_colored_polygon(inner, Toon.CREAM)


func _draw_near(beat: float) -> void:
	_draw_props(_near_props, NEAR_W, _scroll * near_scroll, beat)
	var off: float = fposmod(_scroll * near_scroll, NEAR_W)
	draw_set_transform(Vector2(-off, 0), 0.0, Vector2.ONE)
	Toon.draw_shape(self, _ground, Toon.GROUND.lerp(Toon.PLUM_DARK, 0.35), Toon.OUTLINE_PROP)
	for t: PackedVector2Array in _tufts:
		Toon.draw_shape(self, t, Toon.MOSS.lerp(Toon.PLUM_DARK, 0.3), 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_calm_overlay() -> void:
	# Darkens and mutes the middle so the targets always read against it.
	var c0 := Color(Toon.NIGHT, 0.0)
	var c1 := Color(Toon.NIGHT, calm_strength)
	var xs: Array[float] = [130.0, 420.0, 860.0, 1150.0]
	draw_polygon(PackedVector2Array([Vector2(xs[0], 0), Vector2(xs[1], 0), Vector2(xs[1], STAGE_H), Vector2(xs[0], STAGE_H)]),
		PackedColorArray([c0, c1, c1, c0]))
	draw_rect(Rect2(xs[1], 0, xs[2] - xs[1], STAGE_H), c1)
	draw_polygon(PackedVector2Array([Vector2(xs[2], 0), Vector2(xs[3], 0), Vector2(xs[3], STAGE_H), Vector2(xs[2], STAGE_H)]),
		PackedColorArray([c1, c0, c0, c1]))


func _draw_flies() -> void:
	for f: Array in _flies:
		var b: Vector2 = f[0]
		var t: float = _clock * f[2] + f[1]
		var p := b + Vector2(sin(t * 1.1) * 26.0 + sin(t * 0.37) * 14.0, sin(t * 0.8 + 1.0) * 18.0)
		var glow: float = 0.55 + 0.45 * sin(_clock * 1.7 + f[1] * 3.0)
		Toon.draw_glow(self, p, 9.0, Color(Toon.CANDLE, 0.7 * glow), 3)
		draw_circle(p, 2.0, Color(Toon.CANDLE.lerp(Toon.CREAM, 0.4), 0.55 + 0.4 * glow))


func _vignette(col: Color, w: float, h: float) -> void:
	var c1 := col
	var c0 := Color(col.r, col.g, col.b, 0.0)
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, STAGE_H), Vector2(0, STAGE_H)]),
		PackedColorArray([c1, c0, c0, c1]))
	draw_polygon(PackedVector2Array([Vector2(STAGE_W - w, 0), Vector2(STAGE_W, 0), Vector2(STAGE_W, STAGE_H),
		Vector2(STAGE_W - w, STAGE_H)]), PackedColorArray([c0, c1, c1, c0]))
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(STAGE_W, 0), Vector2(STAGE_W, h), Vector2(0, h)]),
		PackedColorArray([c1, c1, c0, c0]))
	draw_polygon(PackedVector2Array([Vector2(0, STAGE_H - h), Vector2(STAGE_W, STAGE_H - h), Vector2(STAGE_W, STAGE_H),
		Vector2(0, STAGE_H)]), PackedColorArray([c0, c0, c1, c1]))


func _draw_edge_mood(beat: float) -> void:
	if beat_light > 0.0:
		_vignette(Color(Toon.CANDLE, beat_light * beat), 300.0, 120.0)
	if _fight_t > 0.0:
		draw_rect(Rect2(0, 0, STAGE_W, STAGE_H), Color(fight_tint, fight_tint_strength * _fight_t))
		_vignette(Color(fight_tint, 0.22 * _fight_t), 260.0, 110.0)
	if _flash_t > 0.0:
		_vignette(Color(_flash_col, 0.6 * _flash_t * _flash_t), 280.0, 130.0)
