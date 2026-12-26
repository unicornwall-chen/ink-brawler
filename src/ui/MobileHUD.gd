class_name MobileHUD
extends CanvasLayer
## 手機橫屏觸控層。
## 左半邊：按下處動態生成跟隨式虛擬搖桿，量化為 8 方向；同一方向快推兩次進入奔跑。
## 右半邊：6 顆 TouchScreenButton（普攻、跳躍、衝刺、絕技、道具、無雙大招），按下時輕震動。
##
## 節點樹：
## MobileHUD (CanvasLayer)
## ├── TouchArea (Control)            全螢幕，負責左半邊的搖桿觸控
## ├── Joystick (Node2D)
## │   ├── Base (Sprite2D)
## │   └── Knob (Sprite2D)
## └── Buttons (Control)
##     ├── AttackButton / JumpButton / SkillButton / ItemButton / UltimateButton / DashButton (TouchScreenButton)

signal move_changed(direction: Vector2, running: bool)
signal button_pressed(action: StringName)
signal button_released(action: StringName)

const ACTIONS: Array[StringName] = [&"attack", &"jump", &"skill", &"item", &"ultimate", &"dash"]

@export_group("搖桿")
@export var joystick_radius: float = 165.0
@export var dead_zone: float = 0.18
## 放開後再推的時間內，算作第二次推。
@export var double_push_window_ms: int = 280
## 判定為「推」的最小偏移比例。
@export var push_threshold: float = 0.55

@export_group("震動")
@export var vibrate_buttons: bool = true
@export var vibrate_ms: int = 18

@onready var touch_area: Control = $TouchArea
@onready var joystick: Node2D = $Joystick
@onready var knob: Sprite2D = $Joystick/Knob
@onready var buttons: Control = $Buttons

## 8 方向之一或零向量。
var move_direction: Vector2 = Vector2.ZERO
var is_running: bool = false

var _joy_touch: int = -1
var _joy_origin: Vector2 = Vector2.ZERO
var _last_push_dir: Vector2 = Vector2.ZERO
var _last_push_time_ms: int = -100000
var _was_pushed: bool = false
var _button_touch_owner: Dictionary = {}


func _ready() -> void:
	joystick.visible = false
	touch_area.gui_input.connect(_on_touch_area_input)
	_layout_buttons()
	get_viewport().size_changed.connect(_layout_buttons)
	SafeArea.changed.connect(_layout_buttons)
	for action: StringName in ACTIONS:
		var btn: TouchScreenButton = _button_for(action)
		if btn == null:
			push_warning("MobileHUD 缺少按鈕：" + String(action))
			continue
		btn.pressed.connect(_on_button_pressed.bind(action))
		btn.released.connect(_on_button_released.bind(action))


## 按鈕大小分三級：普攻最大，跳躍、衝刺中等，其餘小。值是 [圓心離右下角的位置, 直徑]。
const LAYOUT: Dictionary = {
	&"attack": [Vector2(-140, -140), 240.0],
	&"jump": [Vector2(-346, -118), 168.0],
	&"dash": [Vector2(-532, -118), 168.0],
	&"skill": [Vector2(-352, -290), 142.0],
	&"ultimate": [Vector2(-228, -366), 142.0],
	&"item": [Vector2(-82, -358), 142.0],
}
const ALPHA_IDLE: float = 0.65        # 平常半透明，看得到後面的敵人
const ALPHA_OFF: float = 0.32         # 現在不能用
const HOLD_SEC: float = 0.32          # 道具鍵按這麼久就展開行囊

signal item_held                       # 長按道具鍵

## 由關卡更新：這顆鍵能不能用、是不是該亮起來。
var usable: Dictionary = {}
var highlight: Dictionary = {}
var _item_t: float = -1.0


## 按鈕靠右下角擺，畫面因 expand 變寬時仍貼著右邊；有瀏海或手勢列時往內讓開。
func _layout_buttons() -> void:
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var inset := Vector2(maxf(0.0, SafeArea.right - 10.0), maxf(0.0, SafeArea.bottom - 20.0))
	for action: StringName in ACTIONS:
		var btn: TouchScreenButton = _button_for(action)
		if btn != null:
			var d: float = LAYOUT[action][1]
			btn.scale = Vector2.ONE * d / btn.texture_normal.get_size().x
			btn.position = vp + (LAYOUT[action][0] as Vector2) - Vector2(d, d) * 0.5 - inset


func _process(delta: float) -> void:
	for action: StringName in ACTIONS:
		var btn: TouchScreenButton = _button_for(action)
		if btn == null:
			continue
		var a: float = ALPHA_IDLE
		if not bool(usable.get(action, true)):
			a = ALPHA_OFF
		elif btn.is_pressed() or bool(highlight.get(action, false)):
			a = 1.0
		btn.modulate.a = move_toward(btn.modulate.a, a, delta * (12.0 if a > btn.modulate.a else 4.0))
	if _item_t >= 0.0:
		_item_t += delta
		if _item_t >= HOLD_SEC:
			_item_t = -1.0
			if vibrate_buttons:
				Input.vibrate_handheld(30)
			item_held.emit()


func _button_for(action: StringName) -> TouchScreenButton:
	var node_name: String = String(action).capitalize().replace(" ", "") + "Button"
	return buttons.get_node_or_null(NodePath(node_name)) as TouchScreenButton


# ---------- 搖桿 ----------

func _on_touch_area_input(event: InputEvent) -> void:
	var half_w: float = touch_area.size.x * 0.5
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		if touch.pressed:
			if _joy_touch == -1 and touch.position.x < half_w:
				_start_joystick(touch.index, touch.position)
				touch_area.accept_event()
		elif touch.index == _joy_touch:
			_end_joystick()
			touch_area.accept_event()
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event
		if drag.index == _joy_touch:
			_drag_joystick(drag.position)
			touch_area.accept_event()


func _start_joystick(index: int, pos: Vector2) -> void:
	_joy_touch = index
	_joy_origin = pos
	joystick.global_position = pos
	knob.position = Vector2.ZERO
	joystick.visible = true


func _drag_joystick(pos: Vector2) -> void:
	var offset: Vector2 = pos - _joy_origin
	# 跟隨式：手指超出半徑時，底座跟著移動。
	if offset.length() > joystick_radius:
		_joy_origin = pos - offset.normalized() * joystick_radius
		joystick.global_position = _joy_origin
		offset = pos - _joy_origin
	knob.position = offset
	var strength: float = offset.length() / joystick_radius
	var new_dir: Vector2 = Vector2.ZERO
	if strength >= dead_zone:
		new_dir = _quantize_8(offset)
	_update_run(new_dir, strength)
	if new_dir != move_direction:
		move_direction = new_dir
	move_changed.emit(move_direction, is_running)


func _end_joystick() -> void:
	_joy_touch = -1
	joystick.visible = false
	move_direction = Vector2.ZERO
	is_running = false
	_was_pushed = false
	move_changed.emit(move_direction, is_running)


## 暫停或切出遊戲時收掉搖桿，避免手指離開後角色繼續走。
func reset_touch() -> void:
	_item_t = -1.0
	if _joy_touch != -1:
		_end_joystick()


func _quantize_8(v: Vector2) -> Vector2:
	var step: float = PI / 4.0
	var angle: float = roundf(v.angle() / step) * step
	return Vector2(cos(angle), sin(angle))   # 長度固定為 1，斜走不會變快


func _update_run(dir: Vector2, strength: float) -> void:
	var pushed: bool = dir != Vector2.ZERO and strength >= push_threshold
	if pushed and not _was_pushed:
		var now: int = Time.get_ticks_msec()
		if dir == _last_push_dir and now - _last_push_time_ms <= double_push_window_ms:
			is_running = true
		elif dir != _last_push_dir:
			is_running = false
		_last_push_dir = dir
		_last_push_time_ms = now
	if dir == Vector2.ZERO:
		is_running = false
	_was_pushed = pushed


# ---------- 按鈕 ----------

func _on_button_pressed(action: StringName) -> void:
	if vibrate_buttons:
		Input.vibrate_handheld(vibrate_ms)
	if action == &"item":
		_item_t = 0.0            # 放開才使用；按久一點改成展開行囊
		return
	button_pressed.emit(action)


func _on_button_released(action: StringName) -> void:
	if action == &"item" and _item_t >= 0.0:
		_item_t = -1.0
		button_pressed.emit(action)
	button_released.emit(action)
