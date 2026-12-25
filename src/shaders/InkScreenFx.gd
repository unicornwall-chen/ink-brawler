## InkScreenFx.gd — 全螢幕宣紙後處理的控制腳本
## 掛在後處理用的 ColorRect 上（材質須為 ink_paper_screen.gdshader 的 ShaderMaterial）。
## 用法：
##   InkScreenFx 節點加入群組 "ink_screen_fx"（腳本已自動加入）
##   大招開始：get_tree().call_group("ink_screen_fx", "play_ultimate", caster, 0.25)
##   大招結束：get_tree().call_group("ink_screen_fx", "end_ultimate", 0.35)
class_name InkScreenFx
extends ColorRect

## 要突顯的節點（通常是放奧義的主角）。留空就不做亮區。
@export var focus_target: Node2D

var _mat: ShaderMaterial
var _tween: Tween


func _ready() -> void:
	add_to_group("ink_screen_fx")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = material as ShaderMaterial
	if _mat == null:
		push_warning("InkScreenFx：ColorRect 沒有 ShaderMaterial")
		set_process(false)


func _process(_delta: float) -> void:
	var vp_size: Vector2 = get_viewport_rect().size
	if vp_size.y > 0.0:
		_mat.set_shader_parameter("screen_aspect", vp_size.x / vp_size.y)
	if is_instance_valid(focus_target) and vp_size.x > 0.0:
		# 角色的畫布座標 → 螢幕 UV
		var screen_pos: Vector2 = focus_target.get_global_transform_with_canvas().origin
		_mat.set_shader_parameter("focus_uv", screen_pos / vp_size)
		_mat.set_shader_parameter("focus_enabled", 1.0)
	else:
		_mat.set_shader_parameter("focus_enabled", 0.0)


## 平滑壓暗背景。fade_in 是秒數。
func play_ultimate(target: Node2D = null, fade_in: float = 0.25) -> void:
	if target != null:
		focus_target = target
	_tween_dim(1.0, fade_in)


## 平滑恢復。
func end_ultimate(fade_out: float = 0.35) -> void:
	_tween_dim(0.0, fade_out)


func _tween_dim(value: float, duration: float) -> void:
	if _mat == null:
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	var from: float = 0.0
	var cur: Variant = _mat.get_shader_parameter("ultimate_dim")
	if cur != null:
		from = cur
	_tween = create_tween()
	_tween.tween_method(
		func(v: float) -> void: _mat.set_shader_parameter("ultimate_dim", v),
		from, value, duration
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
