class_name FxBolt
extends Node2D
## 落雷：每隔幾格重畫一次鋸齒，地面留一圈亮光。

var color: Color = Color(1.0, 0.9, 0.45)
var width: float = 9.0
var life: float = 0.26
var _t: float = 0.0
var _pts: PackedVector2Array = PackedVector2Array()
var _next: float = 0.0

func _process(delta: float) -> void:
	_t += delta
	if _t >= life:
		queue_free()
		return
	if _t >= _next:
		_next = _t + 0.05
		_pts.clear()
		var y: float = -900.0
		var x: float = randf_range(-60.0, 60.0)
		while y < 0.0:
			_pts.append(Vector2(x * clampf(-y / 300.0, 0.0, 1.0) + randf_range(-26.0, 26.0) * clampf(-y / 120.0, 0.0, 1.0), y))
			y += randf_range(45.0, 90.0)
		_pts.append(Vector2.ZERO)
	queue_redraw()

func _draw() -> void:
	if _pts.size() < 2:
		return
	var a: float = 1.0 - _t / life
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.42))
	draw_circle(Vector2.ZERO, 90.0, Color(color, 0.35 * a))
	draw_set_transform(Vector2.ZERO)
	draw_polyline(_pts, Color(0.08, 0.07, 0.1, 0.7 * a), width * 2.4, true)
	draw_polyline(_pts, Color(color, a), width * 1.3, true)
	draw_polyline(_pts, Color(1, 1, 1, a), width * 0.5, true)
