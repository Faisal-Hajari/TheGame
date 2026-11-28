class_name Toon
extends RefCounted
## Shared storybook drawing helpers and palette (see docs/art-direction.md).
## Every art script draws through these so outlines, colours and eyes match.

const INK := Color("1c1220")
const NIGHT := Color("231a33")
const PLUM_DARK := Color("3a2747")
const PLUM := Color("5b3c66")
const PLUM_LIGHT := Color("80608a")
const GROUND := Color("4a3550")
const MOSS := Color("4f7a5a")
const CREAM := Color("f3e6cf")
const CANDLE := Color("ffcf6b")
const RED := Color("e0393e")
const GOLD := Color("f2b134")
const LEAF := Color("6fcf7a")
const SKY_BLUE := Color("7fb6e6")
## Grass/earth beside the road; the stage ground and the road strip share it so they read as one place.
const VERGE := Color("453049")
## Red wash used at the screen edges during a fight (stage and road strip).
const FIGHT_TINT := Color(0.75, 0.12, 0.16)

const OUTLINE_CHARACTER: float = 4.0
const OUTLINE_PROP: float = 3.0
const OUTLINE_FAR: float = 2.0


## Points of an ellipse. wobble (px) adds a stable hand-drawn irregularity seeded by `wobble_seed`.
static func ellipse(center: Vector2, radii: Vector2, segments: int = 32,
		wobble: float = 0.0, wobble_seed: int = 0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i: int in segments:
		var a: float = TAU * i / segments
		var r := radii
		if wobble > 0.0:
			var n: float = sin(a * 3.0 + wobble_seed * 1.7) * 0.6 + sin(a * 5.0 + wobble_seed * 0.9) * 0.4
			r += Vector2.ONE * n * wobble
		pts.append(center + Vector2(cos(a) * r.x, sin(a) * r.y))
	return pts


## Darker, cooler (purple-shifted) shade of a colour, per the hue-shift ramp rule.
static func shade(c: Color, amount: float = 0.25) -> Color:
	return c.lerp(Color("2a1a4a"), amount)


## Lighter, warmer highlight of a colour.
static func highlight(c: Color, amount: float = 0.25) -> Color:
	return c.lerp(CREAM, amount)


## Filled polygon with an ink outline. `points` must be a simple (non-self-intersecting) closed shape.
static func draw_shape(ci: CanvasItem, points: PackedVector2Array, fill: Color,
		outline_width: float = OUTLINE_CHARACTER, outline: Color = INK) -> void:
	if points.size() < 3:
		return
	ci.draw_colored_polygon(points, fill)
	if outline_width > 0.0:
		var closed := points.duplicate()
		closed.append(points[0])
		ci.draw_polyline(closed, outline, outline_width, true)


## Ellipse shape with outline, optional wobble.
static func draw_blob(ci: CanvasItem, center: Vector2, radii: Vector2, fill: Color,
		outline_width: float = OUTLINE_CHARACTER, wobble: float = 0.0, wobble_seed: int = 0) -> void:
	draw_shape(ci, ellipse(center, radii, 36, wobble, wobble_seed), fill, outline_width)


## Big cartoon eye. look: -1..1 pupil offset. closed: sleepy arc instead of an open eye.
static func draw_eye(ci: CanvasItem, center: Vector2, size: float, look: Vector2 = Vector2.ZERO,
		closed: bool = false) -> void:
	if closed:
		var arc := PackedVector2Array()
		for i: int in 9:
			var a: float = PI * i / 8.0
			arc.append(center + Vector2(-cos(a) * size, sin(a) * size * 0.45))
		ci.draw_polyline(arc, INK, maxf(2.0, size * 0.28), true)
		return
	draw_blob(ci, center, Vector2(size, size * 1.15), CREAM, maxf(2.0, size * 0.22))
	var pupil: Vector2 = center + look * size * 0.35
	ci.draw_colored_polygon(ellipse(pupil, Vector2(size * 0.55, size * 0.7), 20), INK)
	ci.draw_circle(pupil + Vector2(-size * 0.2, -size * 0.25), size * 0.18, CREAM)


## Soft radial glow (many faint stacked circles so no banding shows), e.g. candle light.
## `rings` scales the smoothness; the centre reaches roughly half of color.a.
static func draw_glow(ci: CanvasItem, center: Vector2, radius: float, color: Color, rings: int = 6) -> void:
	var steps: int = maxi(rings * 3, 9)
	var a: float = color.a * 0.72 / steps
	for i: int in steps:
		var t: float = float(steps - i) / steps
		ci.draw_circle(center, radius * t, Color(color, a))


## Colour fading in from the left and right edges of the band y0..y1 (mood tint, hit flash).
static func draw_side_vignette(ci: CanvasItem, y0: float, y1: float, color: Color, width: float,
		screen_w: float = 1280.0) -> void:
	var c0 := Color(color, 0.0)
	ci.draw_polygon(PackedVector2Array([Vector2(0, y0), Vector2(width, y0), Vector2(width, y1), Vector2(0, y1)]),
		PackedColorArray([color, c0, c0, color]))
	ci.draw_polygon(PackedVector2Array([Vector2(screen_w - width, y0), Vector2(screen_w, y0),
		Vector2(screen_w, y1), Vector2(screen_w - width, y1)]), PackedColorArray([c0, color, color, c0]))


## Storybook panel: slightly crooked rounded box with a thick ink outline and a light top-left edge.
static func draw_panel(ci: CanvasItem, rect: Rect2, fill: Color, outline_width: float = 5.0) -> void:
	var pts := PackedVector2Array()
	var r: float = minf(22.0, minf(rect.size.x, rect.size.y) * 0.5)
	var corners: Array[Vector2] = [rect.position + Vector2(r, r), Vector2(rect.end.x - r, rect.position.y + r),
		rect.end - Vector2(r, r), Vector2(rect.position.x + r, rect.end.y - r)]
	var skew: Array[Vector2] = [Vector2(0, 3), Vector2(2, -2), Vector2(-1, 3), Vector2(-2, -1)]
	for k: int in 4:
		for i: int in 7:
			var a: float = PI + PI * 0.5 * k + PI * 0.5 * i / 6.0
			pts.append(corners[k] + skew[k] + Vector2(cos(a), sin(a)) * r)
	draw_shape(ci, pts, fill, outline_width)
	var hl := PackedVector2Array()
	for i: int in 7:
		var a: float = PI + PI * 0.5 * i / 6.0
		hl.append(corners[0] + skew[0] + Vector2(cos(a), sin(a)) * (r - outline_width - 3.0))
	hl.append(corners[1] + skew[1] + Vector2(0, -(r - outline_width - 3.0)))
	ci.draw_polyline(hl, highlight(fill, 0.22), 3.0, true)


## Flat ground shadow under a character.
static func draw_shadow(ci: CanvasItem, center: Vector2, width: float) -> void:
	ci.draw_colored_polygon(ellipse(center, Vector2(width * 0.5, width * 0.14), 20), Color(INK, 0.3))


## Text with a thick ink outline using the fallback font.
static func draw_text(ci: CanvasItem, pos: Vector2, text: String, size: int, color: Color = CREAM,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	var font: Font = ThemeDB.fallback_font
	ci.draw_string_outline(font, pos, text, align, width, size, maxi(4, size / 5), INK)
	ci.draw_string(font, pos, text, align, width, size, color)
