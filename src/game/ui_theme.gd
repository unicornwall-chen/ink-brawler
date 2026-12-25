class_name UiKit
extends RefCounted

static var _font: Font

static func font() -> Font:
	if _font == null:
		if ResourceLoader.exists("res://assets/ui/wenkai_tc_bold.ttf"):
			_font = load("res://assets/ui/wenkai_tc_bold.ttf")
		elif ResourceLoader.exists("res://assets/ui/serif_cjk.ttc"):
			_font = load("res://assets/ui/serif_cjk.ttc")
		else:
			var sf := SystemFont.new()
			sf.font_names = PackedStringArray(["Noto Serif CJK TC", "Songti TC", "PMingLiU", "PingFang TC", "Microsoft JhengHei", "Noto Sans CJK TC"])
			_font = sf
	return _font

## 全遊戲統一使用同一套完整繁體書法楷體，避免缺字退回造成同一排字體不統一。
static func brush_font() -> Font:
	return font()

static func label(text: String, size: int, color: Color = Color(0.12, 0.12, 0.14)) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_override("font", font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

static func styled_label(text: String, size: int, color: Color, outline_color: Color, outline_size: int = 4, use_brush: bool = false) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_override("font", brush_font() if use_brush else font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", outline_color)
	l.add_theme_constant_override("outline_size", outline_size)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	return l

static func button(text: String, size: int = 40) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.add_theme_font_override("font", font())
	b.add_theme_font_size_override("font_size", size)
	b.custom_minimum_size = Vector2(360, 90)
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.15, 0.15, 0.18, 0.85)
	sb.border_color = Color(0.75, 0.68, 0.5)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(10)
	b.add_theme_stylebox_override("normal", sb)
	var ho: StyleBoxFlat = sb.duplicate()
	ho.bg_color = Color(0.32, 0.12, 0.1, 0.92)
	b.add_theme_stylebox_override("hover", ho)
	b.add_theme_stylebox_override("focus", ho)
	b.add_theme_color_override("font_color", Color(0.95, 0.93, 0.88))
	add_sounds(b)
	return b

static func paper_background(parent: Control) -> TextureRect:
	var t: TextureRect = TextureRect.new()
	t.texture = load("res://assets/bg/paper.jpg")
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	parent.add_child(t)
	cover_viewport(t)
	return t

## 按鈕共用音效。sound 可換成 "ui_back"、"start" 等。
static func add_sounds(b: BaseButton, sound: String = "ui_ok") -> void:
	b.set_meta("sound", sound)
	b.pressed.connect(func() -> void: AudioManager.sfx(String(b.get_meta("sound")), 0.0, 1.0, 0.0))
	b.mouse_entered.connect(func() -> void:
		if not b.disabled:
			AudioManager.sfx("ui_move", -4.0))
	b.focus_entered.connect(func() -> void:
		if Input.is_action_just_pressed("ui_down") or Input.is_action_just_pressed("ui_up") or Input.is_action_just_pressed("ui_left") or Input.is_action_just_pressed("ui_right") or Input.is_action_just_pressed("ui_focus_next"):
			AudioManager.sfx("ui_move", -4.0))

## 版面以 1920x1080 設計。螢幕更寬或更高時，把整個畫面置中。
static func center_design(root: Control) -> void:
	root.set_anchors_preset(Control.PRESET_TOP_LEFT)
	var fit: Callable = func() -> void:
		if is_instance_valid(root) and root.is_inside_tree():
			root.size = Vector2(1920, 1080)
			root.position = (root.get_viewport_rect().size - Vector2(1920, 1080)) * 0.5
	fit.call()
	root.get_viewport().size_changed.connect(fit)
	root.tree_exiting.connect(func() -> void:
		if root.get_viewport().size_changed.is_connected(fit):
			root.get_viewport().size_changed.disconnect(fit))

## 讓背景類元件鋪滿整個螢幕（不受 center_design 位移影響）。
static func cover_viewport(c: Control) -> void:
	c.set_anchors_preset(Control.PRESET_TOP_LEFT)
	var fit: Callable = func() -> void:
		if is_instance_valid(c) and c.is_inside_tree():
			var vp: Vector2 = c.get_viewport_rect().size
			c.size = vp
			c.position = (Vector2(1920, 1080) - vp) * 0.5 if c.get_parent() is Control else Vector2.ZERO
	fit.call()
	c.get_viewport().size_changed.connect(fit)
	c.tree_exiting.connect(func() -> void:
		if c.get_viewport().size_changed.is_connected(fit):
			c.get_viewport().size_changed.disconnect(fit))
