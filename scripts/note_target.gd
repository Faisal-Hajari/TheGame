class_name NoteTarget
extends Node2D
## One circular target with a shrinking approach ring. Main sets position.

const FADE_IN: float = 0.12

var hit_time: float = 0.0
var kind: RunState.Kind = RunState.Kind.TRAVEL
var radius: float = 44.0

var _approach_time: float = 1.0
var _now: float = -INF
var _finished: bool = false


func setup(time: float, note_kind: RunState.Kind, note_radius: float, approach_time: float) -> void:
	hit_time = time
	kind = note_kind
	radius = note_radius
	_approach_time = maxf(approach_time, 0.001)
	modulate.a = 0.0
	queue_redraw()


func set_kind(note_kind: RunState.Kind) -> void:
	kind = note_kind
	queue_redraw()


func update_time(now: float) -> void:
	if _finished:
		return
	_now = now
	var since_appear: float = now - (hit_time - _approach_time)
	modulate.a = clampf(since_appear / FADE_IN, 0.0, 1.0)
	queue_redraw()


func finish(hit: bool) -> void:
	if _finished:
		return
	_finished = true
	queue_redraw()
	var tween: Tween = create_tween().set_parallel(true)
	if hit:
		tween.tween_property(self, "scale", Vector2(1.5, 1.5), 0.15).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tween.tween_property(self, "modulate:a", 0.0, 0.15)
	else:
		tween.tween_property(self, "modulate", Color(0.5, 0.5, 0.5, 0.0), 0.3)
	tween.chain().tween_callback(queue_free)


static func color_for(note_kind: RunState.Kind) -> Color:
	match note_kind:
		RunState.Kind.TRAVEL:
			return Color(0.25, 0.8, 0.4)
		RunState.Kind.ATTACK:
			return Color(0.9, 0.25, 0.25)
		RunState.Kind.BLOCK:
			return Color(0.95, 0.75, 0.2)
	return Color.WHITE


static func draw_icon(ci: CanvasItem, center: Vector2, note_kind: RunState.Kind, r: float) -> void:
	var base: Color = color_for(note_kind)
	ci.draw_circle(center, r, base.darkened(0.55))
	ci.draw_arc(center, r, 0.0, TAU, 48, base.lightened(0.25), maxf(3.0, r * 0.08), true)
	var w: float = maxf(3.0, r * 0.14)
	var white: Color = Color.WHITE
	match note_kind:
		RunState.Kind.TRAVEL:
			# Two chevrons pointing right.
			for dx: float in [-0.28, 0.12]:
				var x: float = center.x + r * dx
				ci.draw_polyline(PackedVector2Array([
					Vector2(x, center.y - r * 0.42),
					Vector2(x + r * 0.34, center.y),
					Vector2(x, center.y + r * 0.42)]), white, w, true)
		RunState.Kind.ATTACK:
			# Crossed strokes (X) with a hub.
			var s: float = r * 0.45
			ci.draw_line(center + Vector2(-s, -s), center + Vector2(s, s), white, w, true)
			ci.draw_line(center + Vector2(s, -s), center + Vector2(-s, s), white, w, true)
			ci.draw_circle(center, w * 0.9, white)
		RunState.Kind.BLOCK:
			# Shield: white body with a darker inset.
			var top: float = center.y - r * 0.5
			var side: float = r * 0.42
			var pts: PackedVector2Array = PackedVector2Array([
				Vector2(center.x - side, top),
				Vector2(center.x + side, top),
				Vector2(center.x + side, center.y + r * 0.05),
				Vector2(center.x, center.y + r * 0.55),
				Vector2(center.x - side, center.y + r * 0.05)])
			ci.draw_colored_polygon(pts, white)
			var inner: PackedVector2Array = PackedVector2Array([
				Vector2(center.x - side * 0.55, top + r * 0.14),
				Vector2(center.x + side * 0.55, top + r * 0.14),
				Vector2(center.x + side * 0.55, center.y),
				Vector2(center.x, center.y + r * 0.3),
				Vector2(center.x - side * 0.55, center.y)])
			ci.draw_colored_polygon(inner, base.darkened(0.2))


func _draw() -> void:
	draw_icon(self, Vector2.ZERO, kind, radius)
	if _finished or _now == -INF:
		return
	var k: float = clampf((hit_time - _now) / _approach_time, 0.0, 1.0)
	draw_arc(Vector2.ZERO, radius * (1.0 + 2.0 * k), 0.0, TAU, 64, color_for(kind).lightened(0.4), 4.0, true)
