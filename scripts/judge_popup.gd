class_name JudgePopup
extends Node2D
## Floating grade text: pops in, rises and fades, then frees itself.

const FONT_SIZE: int = 34
const RISE: float = 46.0
const LIFETIME: float = 0.55

var _text: String = ""
var _color: Color = Color.WHITE


## Call before add_child.
func setup(text: String, color: Color) -> void:
	_text = text
	_color = color


func _ready() -> void:
	z_index = 10
	scale = Vector2.ONE * 0.4
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(self, "scale", Vector2.ONE, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_property(self, "position:y", position.y - RISE, LIFETIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(self, "modulate:a", 0.0, LIFETIME * 0.4).set_delay(LIFETIME * 0.6)
	tween.chain().tween_callback(queue_free)


func _draw() -> void:
	Toon.draw_text(self, Vector2(-150.0, FONT_SIZE * 0.35), _text, FONT_SIZE, _color,
			HORIZONTAL_ALIGNMENT_CENTER, 300.0)
