class_name NoteTarget
extends Node2D
## One sticker-style circular target with a closing approach ring. Main sets position.
## The ring radius is radius * (1 + 2k), k = time left / approach time, so it meets the edge at hit_time.

const FADE_IN: float = 0.12
const POP_TIME: float = 0.2

## Seconds a missed target takes to fall off the bottom of the screen.
@export var miss_fall_time: float = 0.7

var hit_time: float = 0.0
var kind: RunState.Kind = RunState.Kind.TRAVEL
var radius: float = 44.0

var _approach_time: float = 1.0
var _now: float = -INF
var _finished: bool = false
var _paired: bool = false


func setup(time: float, note_kind: RunState.Kind, note_radius: float, approach_time: float) -> void:
	hit_time = time
	kind = note_kind
	radius = note_radius
	_approach_time = maxf(approach_time, 0.001)
	modulate.a = 0.0
	scale = Vector2.ONE * 0.6
	# Live targets draw above hit bursts (z 0, same layer) so an effect never hides the next target.
	z_index = 1
	queue_redraw()


func set_kind(note_kind: RunState.Kind) -> void:
	kind = note_kind
	queue_redraw()


## Marks this target as one half of a choice beat: draws an "OR" ribbon under it.
func set_paired(paired: bool) -> void:
	_paired = paired
	queue_redraw()


func update_time(now: float) -> void:
	if _finished:
		return
	_now = now
	var since_appear: float = now - (hit_time - _approach_time)
	modulate.a = clampf(since_appear / FADE_IN, 0.0, 1.0)
	var t: float = clampf(since_appear / POP_TIME, 0.0, 1.0)
	# Ease-out back: overshoots slightly, then settles at 1.
	var back: float = 1.0 + 2.70158 * pow(t - 1.0, 3.0) + 1.70158 * pow(t - 1.0, 2.0)
	scale = Vector2.ONE * (0.6 + 0.4 * back)
	queue_redraw()


func finish(hit: bool) -> void:
	if _finished:
		return
	_finished = true
	z_index = 0
	queue_redraw()
	var tween: Tween = create_tween().set_parallel(true)
	if hit:
		tween.tween_property(self, "scale", Vector2(1.45, 1.45), 0.15).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tween.tween_property(self, "modulate:a", 0.0, 0.15)
	else:
		# A miss drops off the screen: a little hop, then gravity, a spin and a grey-out.
		var side: float = -1.0 if randf() < 0.5 else 1.0
		var drop_y: float = 760.0 - position.y + radius * 2.0
		tween.tween_property(self, "position:y", position.y - 18.0, 0.12).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tween.tween_property(self, "position:y", position.y + drop_y, miss_fall_time).set_delay(0.12) \
				.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tween.tween_property(self, "position:x", position.x + side * 60.0, miss_fall_time + 0.12)
		tween.tween_property(self, "rotation", side * 1.6, miss_fall_time + 0.12).set_ease(Tween.EASE_IN)
		tween.tween_property(self, "modulate", Color(0.55, 0.5, 0.65, 0.85), 0.15)
	tween.chain().tween_callback(queue_free)


static func color_for(note_kind: RunState.Kind) -> Color:
	match note_kind:
		RunState.Kind.TRAVEL:
			return Toon.LEAF
		RunState.Kind.ATTACK:
			return Toon.RED
		RunState.Kind.BLOCK:
			return Toon.GOLD
	return Toon.CREAM


## Ink-outlined white stroke with round caps/joins.
static func _stroke(ci: CanvasItem, pts: PackedVector2Array, w: float, color: Color = Color.WHITE) -> void:
	var ink_w: float = w + maxf(4.0, w * 0.5)
	ci.draw_polyline(pts, Toon.INK, ink_w, true)
	for p: Vector2 in pts:
		ci.draw_circle(p, ink_w * 0.5, Toon.INK)
	ci.draw_polyline(pts, color, w, true)
	for p: Vector2 in pts:
		ci.draw_circle(p, w * 0.5, color)


## Outline of a sticker of size r. Each kind has its own silhouette as well as its own colour:
## travel = round, attack = spiky burst, block = rounded square.
static func sticker_points(center: Vector2, note_kind: RunState.Kind, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	match note_kind:
		RunState.Kind.ATTACK:
			var spikes: int = 10
			for i: int in spikes * 4:
				var a: float = TAU * i / (spikes * 4) - PI * 0.5
				# Rounded zig-zag between 0.9r and 1.12r.
				var k: float = 0.5 + 0.5 * cos(float(i) / 4.0 * TAU)
				pts.append(center + Vector2(cos(a), sin(a)) * r * lerpf(0.9, 1.12, k * k))
		RunState.Kind.BLOCK:
			for i: int in 40:
				var a: float = TAU * i / 40.0
				var c: float = cos(a)
				var sn: float = sin(a)
				pts.append(center + Vector2(signf(c) * pow(absf(c), 0.5), signf(sn) * pow(absf(sn), 0.5)) * r * 0.97)
		_:
			pts = Toon.ellipse(center, Vector2(r, r), 36, r * 0.02, 1)
	return pts


## Full sticker: cream rim in the kind's silhouette, coloured face with one shade, white inked icon.
static func draw_icon(ci: CanvasItem, center: Vector2, note_kind: RunState.Kind, r: float) -> void:
	var base: Color = color_for(note_kind)
	Toon.draw_shape(ci, sticker_points(center, note_kind, r), Toon.CREAM, maxf(3.0, r * 0.09))
	var dr: float = r * 0.78
	Toon.draw_shape(ci, sticker_points(center, note_kind, dr), base, maxf(2.0, r * 0.06))
	# One shade: crescent at the bottom-right (light from top-left).
	ci.draw_arc(center, dr * 0.8, 0.15, 1.45, 14, Toon.shade(base, 0.35), maxf(3.0, r * 0.11), true)
	ci.draw_circle(center + Vector2(-dr * 0.5, -dr * 0.52), maxf(2.0, r * 0.07), Toon.highlight(base, 0.6))
	var w: float = maxf(4.0, r * 0.15)
	match note_kind:
		RunState.Kind.TRAVEL:
			# Two chevrons pointing right (walk).
			for dx: float in [-0.3, 0.12]:
				var x: float = center.x + r * dx
				_stroke(ci, PackedVector2Array([
					Vector2(x, center.y - r * 0.36),
					Vector2(x + r * 0.3, center.y),
					Vector2(x, center.y + r * 0.36)]), w)
		RunState.Kind.ATTACK:
			# Bold X slash.
			var s: float = r * 0.38
			_stroke(ci, PackedVector2Array([center + Vector2(-s, -s), center + Vector2(s, s)]), w * 1.1)
			_stroke(ci, PackedVector2Array([center + Vector2(s, -s), center + Vector2(-s, s)]), w * 1.1)
		RunState.Kind.BLOCK:
			# Shield.
			var top: float = center.y - r * 0.4
			var side: float = r * 0.36
			var pts := PackedVector2Array([
				Vector2(center.x - side, top),
				Vector2(center.x, top - r * 0.08),
				Vector2(center.x + side, top),
				Vector2(center.x + side, center.y + r * 0.08),
				Vector2(center.x, center.y + r * 0.5),
				Vector2(center.x - side, center.y + r * 0.08)])
			Toon.draw_shape(ci, pts, Color.WHITE, maxf(3.0, r * 0.09))
			var inner := PackedVector2Array([
				Vector2(center.x - side * 0.5, top + r * 0.14),
				Vector2(center.x + side * 0.5, top + r * 0.14),
				Vector2(center.x + side * 0.5, center.y + r * 0.04),
				Vector2(center.x, center.y + r * 0.28),
				Vector2(center.x - side * 0.5, center.y + r * 0.04)])
			ci.draw_colored_polygon(inner, base)


func _draw() -> void:
	if not _finished and _now != -INF:
		var k: float = clampf((hit_time - _now) / _approach_time, 0.0, 1.0)
		var ring_color: Color = Toon.highlight(color_for(kind), 0.2)
		var rr: float = radius * (1.0 + 2.0 * k) + 2.0
		draw_arc(Vector2.ZERO, rr, 0.0, TAU, 72, Toon.INK, 9.0, true)
		draw_arc(Vector2.ZERO, rr, 0.0, TAU, 72, ring_color, 4.0, true)
	draw_icon(self, Vector2.ZERO, kind, radius)
	if _paired:
		_draw_or_badge()


func _draw_or_badge() -> void:
	var c := Vector2(0.0, radius + 20.0)
	var hw: float = 30.0
	var hh: float = 13.0
	var pts := PackedVector2Array([
		c + Vector2(-hw - 8.0, -hh), c + Vector2(hw + 8.0, -hh),
		c + Vector2(hw, 0.0), c + Vector2(hw + 8.0, hh),
		c + Vector2(-hw - 8.0, hh), c + Vector2(-hw, 0.0)])
	Toon.draw_shape(self, pts, Toon.CREAM, 3.0)
	var font: Font = ThemeDB.fallback_font
	draw_string(font, c + Vector2(-20.0, 7.0), "OR", HORIZONTAL_ALIGNMENT_CENTER, 40.0, 20, Toon.INK)
