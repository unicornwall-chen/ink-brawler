extends Node
## SafeArea（Autoload）：手機瀏海、圓角、手勢列佔掉的邊，換算成遊戲畫面座標。
## 背景照樣鋪滿整個螢幕，只有文字和按鈕要往內讓開。

signal changed

var left: float = 0.0
var top: float = 0.0
var right: float = 0.0
var bottom: float = 0.0

var _sim: Array = []            # 測試用：左、上、右、下各佔畫面的比例
var _view: JavaScriptObject
var _wait: float = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_feature("web"):
		_view = JavaScriptBridge.get_interface("InkView")
	set_process(_view != null)
	get_viewport().size_changed.connect(refresh)
	refresh()

## 手機轉 180 度時畫面大小不變、瀏海卻換邊，所以網頁版每半秒看一次。
func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.5
		refresh()

func refresh() -> void:
	var f: Array = [0.0, 0.0, 0.0, 0.0]
	if not _sim.is_empty():
		f = _sim
	elif _view != null:
		var parts: PackedStringArray = String(_view.safe()).split(",")
		if parts.size() == 4:
			for i in 4:
				f[i] = clampf(float(parts[i]), 0.0, 0.2)
	elif OS.has_feature("mobile"):
		var win: Vector2 = Vector2(DisplayServer.window_get_size())
		var r: Rect2 = Rect2(DisplayServer.get_display_safe_area())
		if win.x > 0.0 and win.y > 0.0 and r.has_area():
			f = [r.position.x / win.x, r.position.y / win.y, 1.0 - r.end.x / win.x, 1.0 - r.end.y / win.y]
			for i in 4:
				f[i] = clampf(f[i], 0.0, 0.2)
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var now: Array = [f[0] * vp.x, f[1] * vp.y, f[2] * vp.x, f[3] * vp.y]
	if absf(now[0] - left) + absf(now[1] - top) + absf(now[2] - right) + absf(now[3] - bottom) < 0.5:
		return
	left = now[0]
	top = now[1]
	right = now[2]
	bottom = now[3]
	changed.emit()

func simulate(l: float, t: float, r: float, b: float) -> void:
	_sim = [l, t, r, b]
	refresh()
