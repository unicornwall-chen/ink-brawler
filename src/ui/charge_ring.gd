class_name ChargeRing
extends Node2D
## 疊在觸控按鈕上的充能顯示：還沒滿時按鈕變暗、外圈慢慢繞滿；滿了就發光跳動並寫上「可放」。

var value: float = 0.0            # 0～1
var color: Color = Color(1.0, 0.82, 0.35)
var radius: float = 100.0
var ready_text: String = "可放"
var key_hint: String = ""
var text_scale: float = 1.0       # 小按鈕上的字要放大，才看得清楚
var _t: float = 0.0
var _shown: float = 0.0
var _pop: float = 0.0             # 剛充滿時放大一下
var _deny: float = 0.0            # 按了但不夠時閃紅

func set_value(v: float) -> void:
	v = clampf(v, 0.0, 1.0)
	if v >= 1.0 and value < 1.0:
		_pop = 1.0
	value = v

func deny() -> void:
	_deny = 1.0

func _process(delta: float) -> void:
	_t += delta
	_shown = lerpf(_shown, value, minf(1.0, delta * 12.0))
	_pop = maxf(0.0, _pop - delta * 1.8)
	_deny = maxf(0.0, _deny - delta * 2.6)
	queue_redraw()

func _draw() -> void:
	var full: bool = value >= 1.0
	var r: float = radius
	if not full:
		# 未充滿的部分用扇形遮暗，像時鐘一樣退開
		var pts := PackedVector2Array([Vector2.ZERO])
		var from: float = -PI * 0.5 + TAU * _shown
		for i in 33:
			var a: float = lerpf(from, PI * 1.5, float(i) / 32.0)
			pts.append(Vector2(cos(a), sin(a)) * r)
		if _shown < 0.985:
			draw_colored_polygon(pts, Color(0.03, 0.03, 0.05, 0.66))
		draw_arc(Vector2.ZERO, r + 7.0, 0.0, TAU, 56, Color(0.05, 0.05, 0.07, 0.55), 12.0, true)
		if _shown > 0.01:
			draw_arc(Vector2.ZERO, r + 7.0, -PI * 0.5, -PI * 0.5 + TAU * _shown, 56, Color(color, 0.95), 9.0, true)
		_text("%d%%" % int(floor(value * 100.0)), Color(1, 1, 1, 0.95), 40)
	else:
		var p: float = 0.5 + 0.5 * sin(_t * 6.0)
		draw_arc(Vector2.ZERO, r + 9.0 + 5.0 * p, 0.0, TAU, 64, Color(color, 0.35 + 0.3 * p), 16.0, true)
		draw_arc(Vector2.ZERO, r + 7.0, 0.0, TAU, 64, Color(1.0, 0.97, 0.85), 7.0, true)
		for i in 3:
			var a: float = _t * 2.4 + TAU * float(i) / 3.0
			draw_circle(Vector2(cos(a), sin(a)) * (r + 8.0), 9.0, Color(1.0, 0.98, 0.9))
		if _pop > 0.0:
			draw_arc(Vector2.ZERO, r + 8.0 + 90.0 * (1.0 - _pop), 0.0, TAU, 64, Color(color, _pop), 14.0 * _pop + 2.0, true)
		_text(ready_text, Color(1.0, 0.95, 0.72), 38)
	if _deny > 0.0:
		draw_arc(Vector2.ZERO, r + 7.0, 0.0, TAU, 56, Color(1.0, 0.25, 0.18, _deny), 12.0, true)

func _text(t: String, c: Color, size: int) -> void:
	size = int(float(size) * text_scale)
	var p := Vector2(-radius, radius * 0.86)
	draw_string_outline(UiKit.font(), p, t, HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, size, 11, Color(0.05, 0.05, 0.07, 0.95))
	draw_string(UiKit.font(), p, t, HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, size, c)
