## InkTrail.gd — 水墨劍氣拖尾（繼承 Line2D）
## 節點樹建議：
##   關卡根節點（或一個專門放特效的 Node2D，不要放在會翻轉 scale.x 的 CombatPivot 底下）
##   └─ InkTrail (Line2D, 本腳本)
## 在 Inspector 指定 tip = 武器尖端的 Marker2D。
## Line2D 設定：joint_mode = Round、begin/end_cap_mode = Round、antialiased = true，
## texture_mode = Stretch，可放一張橫向的毛筆筆觸圖讓邊緣有飛白。
##
## 出招：start_trail()   收招：stop_trail()
## 可在 AnimationPlayer 的 Call Method Track 裡呼叫這兩個方法，對準出招幀。
class_name InkTrail
extends Line2D

## 武器尖端。
@export var tip: Marker2D
## 拖尾保留幾個取樣點。越多越長。60fps 下 14 點約 0.23 秒。
@export_range(2, 64) var max_points: int = 14
## 兩點距離小於此值就不新增，避免原地抖動堆點。
@export var min_distance: float = 3.0
## 停止後每個取樣點淡出的間隔（秒）。
@export var fade_step: float = 0.018
## 寬度漸變曲線（0 = 尾端，1 = 劍尖）。留空會自動產生「尾細、尖粗」的筆鋒。
@export var width_profile: Curve
## 水墨漸層（0 = 尾端，1 = 劍尖）。留空會自動產生「尾淡墨、尖濃墨帶青」。
@export var ink_gradient: Gradient
## 基礎寬度（像素）。
@export var base_width: float = 26.0

var _emitting: bool = false
var _fade_accum: float = 0.0


func _ready() -> void:
	# 不跟著父節點移動或翻轉，點才會停在世界座標上
	top_level = true
	global_transform = Transform2D.IDENTITY
	width = base_width
	joint_mode = Line2D.LINE_JOINT_ROUND
	begin_cap_mode = Line2D.LINE_CAP_ROUND
	end_cap_mode = Line2D.LINE_CAP_ROUND
	antialiased = true
	width_curve = width_profile if width_profile != null else _default_curve()
	gradient = ink_gradient if ink_gradient != null else _default_gradient()
	clear_points()
	set_process(false)


func start_trail() -> void:
	_emitting = true
	_fade_accum = 0.0
	modulate.a = 1.0
	clear_points()
	if tip != null:
		add_point(tip.global_position)
	set_process(true)


func stop_trail() -> void:
	_emitting = false
	# 保持 process，讓尾巴逐點消失


func is_emitting() -> bool:
	return _emitting


func _process(delta: float) -> void:
	if _emitting and tip != null:
		var p: Vector2 = tip.global_position
		if get_point_count() == 0:
			add_point(p)
		else:
			var last: int = get_point_count() - 1
			if get_point_position(last).distance_to(p) >= min_distance:
				add_point(p)
			else:
				# 劍尖幾乎沒動時，更新最後一點，拖尾才會貼著劍尖
				set_point_position(last, p)
		while get_point_count() > max_points:
			remove_point(0)
	elif not _emitting:
		# 收招：從尾端一點一點拿掉，看起來像墨跡自然散掉
		_fade_accum += delta
		while _fade_accum >= fade_step and get_point_count() > 0:
			_fade_accum -= fade_step
			remove_point(0)
		if get_point_count() == 0:
			set_process(false)


func _default_curve() -> Curve:
	var c: Curve = Curve.new()
	c.add_point(Vector2(0.0, 0.0))   # 尾端收成尖
	c.add_point(Vector2(0.35, 0.55))
	c.add_point(Vector2(0.85, 1.0))  # 靠近劍尖最寬
	c.add_point(Vector2(1.0, 0.7))   # 劍尖稍微收筆
	return c


func _default_gradient() -> Gradient:
	var g: Gradient = Gradient.new()
	g.set_color(0, Color(0.10, 0.11, 0.14, 0.0))   # 尾端透明淡墨
	g.set_color(1, Color(0.55, 0.78, 0.85, 0.9))   # 劍尖青白
	g.add_point(0.4, Color(0.12, 0.13, 0.17, 0.55))
	return g
