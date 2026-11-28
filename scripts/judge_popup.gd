class_name JudgePopup
extends Node2D
## Floating grade text: rises and fades, then frees itself.

const FONT_SIZE: int = 26
const RISE: float = 40.0
const LIFETIME: float = 0.5

var _text: String = ""
var _color: Color = Color.WHITE


## Call before add_child.
func setup(text: String, color: Color) -> void:
	_text = text
	_color = color


func _ready() -> void:
	z_index = 10
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(self, "position:y", position.y - RISE, LIFETIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(self, "modulate:a", 0.0, LIFETIME * 0.7).set_delay(LIFETIME * 0.3)
	tween.chain().tween_callback(queue_free)


func _draw() -> void:
	var font: Font = ThemeDB.fallback_font
	var size: Vector2 = font.get_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE)
	var pos: Vector2 = Vector2(-size.x * 0.5, size.y * 0.25)
	draw_string_outline(font, pos, _text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, 6, Color(0.05, 0.05, 0.1, 0.9))
	draw_string(font, pos, _text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, _color)
