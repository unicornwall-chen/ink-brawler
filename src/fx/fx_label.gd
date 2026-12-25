class_name FxLabel
extends Node2D
## 招式名浮字。

var text: String = ""
var h: float = 200.0
var color: Color = Color.WHITE
var size: int = 40
var _t: float = 0.0

func _ready() -> void:
	z_index = 20

func _process(delta: float) -> void:
	_t += delta
	if _t > 1.0:
		queue_free()
	queue_redraw()

func _draw() -> void:
	var a: float = clampf(_t / 0.08, 0.0, 1.0) * (1.0 - clampf((_t - 0.65) / 0.35, 0.0, 1.0))
	var p := Vector2(-300.0, -h - 24.0 * _t)
	draw_string_outline(UiKit.font(), p, text, HORIZONTAL_ALIGNMENT_CENTER, 600.0, size, 9, Color(0.05, 0.05, 0.07, a))
	draw_string(UiKit.font(), p, text, HORIZONTAL_ALIGNMENT_CENTER, 600.0, size, Color(color, a))
