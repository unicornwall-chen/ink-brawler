class_name FxSprite
extends Node2D
## 單張貼圖特效：放大、旋轉、飄移、淡出後自動移除。

var tex: Texture2D
var h: float = 0.0
var tint: Color = Color.WHITE
var sc: Vector2 = Vector2.ONE
var rot: float = 0.0
var life: float = 0.3
var hold: float = 0.0
var grow: float = 0.0
var flip: int = 1
var spin: float = 0.0
var vel: Vector2 = Vector2.ZERO
var vel_h: float = 0.0
var y_bias: float = 4.0
var _t: float = 0.0

func _ready() -> void:
	position.y += y_bias
	h += y_bias

func _process(delta: float) -> void:
	_t += delta
	if _t >= life + hold:
		queue_free()
		return
	position += vel * delta
	h += vel_h * delta
	vel_h -= 260.0 * delta if vel_h != 0.0 else 0.0
	rot += spin * delta
	queue_redraw()

func _draw() -> void:
	if tex == null:
		return
	var u: float = clampf((_t - hold) / life, 0.0, 1.0)
	var k: float = 1.0 + grow * (1.0 - pow(1.0 - clampf(_t / (life + hold), 0.0, 1.0), 2.0))
	var c: Color = tint
	c.a *= 1.0 - u * u
	draw_set_transform(Vector2(0.0, -h), rot, Vector2(sc.x * k * float(flip), sc.y * k))
	draw_texture(tex, -tex.get_size() * 0.5, c)
