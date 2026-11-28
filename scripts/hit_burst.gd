class_name HitBurst
extends Node2D
## One-shot hit effect: inked star, confetti dots and an expanding ring. Frees itself.

const LIFE: float = 0.42

var _color: Color = Toon.CANDLE
var _strength: float = 1.0
var _t: float = 0.0


## Call before add_child. strength 0..1 (Perfect ~1, Good ~0.6, Miss ~0.3).
func setup(color: Color, strength: float) -> void:
	_color = color
	_strength = clampf(strength, 0.0, 1.0)


func _ready() -> void:
	# Above the scenery (tree order) but below live targets (z 1), so a burst never hides the next target.
	z_index = 0


func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var k: float = clampf(_t / LIFE, 0.0, 1.0)
	var e: float = 1.0 - pow(1.0 - k, 3.0)
	modulate.a = 1.0 - smoothstep(0.65, 1.0, k)
	# Ring.
	var rr: float = lerpf(12.0, 46.0 + 50.0 * _strength, e)
	draw_arc(Vector2.ZERO, rr, 0.0, TAU, 40, Toon.INK, 9.0 * (1.0 - k) + 3.0, true)
	draw_arc(Vector2.ZERO, rr, 0.0, TAU, 40, _color, 5.0 * (1.0 - k) + 1.0, true)
	# Star: grows fast, then shrinks away.
	var sz: float = (22.0 + 26.0 * _strength) * clampf(sin(k * PI * 0.9), 0.0, 1.0) * 1.15
	var points: int = 6 if _strength > 0.5 else 5
	var star := PackedVector2Array()
	for i: int in points * 2:
		var a: float = TAU * i / (points * 2) - PI * 0.5 + k * 0.5
		var rad: float = sz if i % 2 == 0 else sz * 0.48
		star.append(Vector2(cos(a), sin(a)) * rad)
	if sz > 2.0:
		Toon.draw_shape(self, star, Toon.highlight(_color, 0.35), 4.0)
		draw_circle(Vector2.ZERO, sz * 0.2, Toon.CREAM)
	# Confetti dots.
	var n: int = 4 + int(6.0 * _strength)
	for i: int in n:
		var a: float = TAU * i / n + 0.35 + (i % 2) * 0.2
		var d: float = e * (46.0 + 44.0 * _strength) * (0.8 + 0.4 * float(i % 3) / 2.0)
		var p: Vector2 = Vector2(cos(a), sin(a)) * d + Vector2(0.0, 12.0 * k * k)
		var dr: float = 6.0 * (1.0 - k) + 2.0
		draw_circle(p, dr + 2.5, Toon.INK)
		draw_circle(p, dr, _color if i % 2 == 0 else Toon.CREAM)
