class_name ScrollingLandscape
extends Control
## 左右無限捲動的山水背景。不論螢幕多寬都會鋪滿。

var texture: Texture2D
var speed: float = 16.0
var scroll: float = 0.0

func _init(scroll_speed: float = 16.0) -> void:
	speed = scroll_speed
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _ready() -> void:
	texture = load("res://assets/bg/title_landscape.jpg")
	UiKit.cover_viewport(self)

func _process(delta: float) -> void:
	scroll = fmod(scroll + speed * delta, 3840.0)
	queue_redraw()

func _draw() -> void:
	var h: float = size.y
	var w: float = 1920.0 * maxf(1.0, h / 1080.0)
	var x: float = -fmod(scroll * w / 1920.0, w * 2.0)
	var k: int = 0
	while x < size.x:
		if x + w > 0.0:
			# 負寬度＝水平翻轉，讓接縫對得起來
			if k % 2 == 1:
				draw_set_transform(Vector2(x + w, 0.0), 0.0, Vector2(-1.0, 1.0))
				draw_texture_rect(texture, Rect2(0.0, 0.0, w, h), false)
				draw_set_transform(Vector2.ZERO)
			else:
				draw_texture_rect(texture, Rect2(x, 0.0, w, h), false)
		x += w
		k += 1
