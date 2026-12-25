extends Control

class InkLandscapeFx extends Control:
	var t: float = 0.0
	var drops: Array[Vector3] = []
	var clouds: Array[Vector4] = []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)
		var rng := RandomNumberGenerator.new()
		rng.seed = 20261225
		for i in 55:
			drops.append(Vector3(rng.randf_range(0.0, 1920.0), rng.randf_range(0.0, 1080.0), rng.randf_range(180.0, 360.0)))
		for i in 9:
			clouds.append(Vector4(rng.randf_range(0.0, 1920.0), rng.randf_range(90.0, 620.0), rng.randf_range(260.0, 560.0), rng.randf_range(18.0, 46.0)))

	func _process(delta: float) -> void:
		t += delta
		for i in drops.size():
			var d: Vector3 = drops[i]
			d.x -= d.z * 0.22 * delta
			d.y += d.z * delta
			if d.y > 1100.0:
				d.y = -20.0
				d.x = fmod(d.x + 2100.0, 2000.0)
			if d.x < -30.0:
				d.x += 1980.0
			drops[i] = d
		for i in clouds.size():
			var c: Vector4 = clouds[i]
			c.x -= c.w * delta
			if c.x < -c.z:
				c.x = 1920.0 + c.z * 0.5
			clouds[i] = c
		queue_redraw()

	func _draw() -> void:
		# 寬螢幕時橫向撐滿
		var vw: float = get_viewport_rect().size.x
		draw_set_transform(Vector2((1920.0 - vw) * 0.5, 0.0), 0.0, Vector2(vw / 1920.0, 1.0))
		# 遠山流動水墨雲霧層
		for c in clouds:
			var y_bob: float = c.y + sin(t * 0.7 + c.x * 0.005) * 10.0
			draw_circle(Vector2(c.x, y_bob), c.z * 0.34, Color(0.96, 0.94, 0.89, 0.16))
			draw_circle(Vector2(c.x + c.z * 0.24, y_bob + 12.0), c.z * 0.28, Color(0.96, 0.94, 0.89, 0.13))
			draw_circle(Vector2(c.x - c.z * 0.22, y_bob + 16.0), c.z * 0.26, Color(0.92, 0.90, 0.84, 0.12))
		# 河面微光漣漪
		for r in 6:
			var rx: float = fmod(220.0 + float(r) * 310.0 - t * 28.0 + 3840.0, 1920.0)
			var ry: float = 690.0 + float(r % 3) * 36.0
			var rw: float = 110.0 + sin(t * 1.4 + float(r)) * 28.0
			draw_line(Vector2(rx, ry), Vector2(rx + rw, ry), Color(0.98, 0.96, 0.90, 0.26), 2.5)
		# 斜落墨雨與飄散墨點
		for d in drops:
			draw_line(Vector2(d.x, d.y), Vector2(d.x - 5.0, d.y + 22.0), Color(0.14, 0.15, 0.18, 0.22), 1.6)


class InkBrushButton extends Button:
	var selected: bool = false
	var primary: bool = false
	var _hover_amt: float = 0.0
	var _t: float = 0.0
	var _seed_val: int = 1

	func setup(label_text: String, font_size: int, is_primary: bool = false, seed_id: int = 1) -> void:
		text = label_text
		primary = is_primary
		_seed_val = seed_id
		flat = true
		focus_mode = Control.FOCUS_ALL
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var empty := StyleBoxEmpty.new()
		for st in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
			add_theme_stylebox_override(st, empty)
		add_theme_font_override("font", UiKit.brush_font())
		add_theme_font_size_override("font_size", font_size)
		add_theme_constant_override("outline_size", 9 if is_primary else 7)
		add_theme_color_override("font_outline_color", Color(0.97, 0.95, 0.90, 0.94))
		add_theme_color_override("font_color", Color(0.08, 0.08, 0.10))
		add_theme_color_override("font_hover_color", Color(0.58, 0.10, 0.08))
		add_theme_color_override("font_focus_color", Color(0.58, 0.10, 0.08))
		add_theme_color_override("font_pressed_color", Color(0.45, 0.06, 0.05))
		UiKit.add_sounds(self, "start" if is_primary else "ui_ok")

	func _process(delta: float) -> void:
		_t += delta
		var active: bool = is_hovered() or has_focus() or selected
		var target: float = 1.0 if active else (0.45 if primary else 0.0)
		_hover_amt = lerpf(_hover_amt, target, minf(1.0, delta * 10.0))
		if selected:
			add_theme_color_override("font_color", Color(0.62, 0.11, 0.09))
		else:
			add_theme_color_override("font_color", Color(0.08, 0.08, 0.10))
		queue_redraw()

	func _draw() -> void:
		var full: float = size.x
		var h: float = size.y
		var w: float = minf(full, get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, get_theme_font_size("font_size")).x + 150.0)
		draw_set_transform(Vector2((full - w) * 0.5, 0.0))
		var cy: float = h * 0.56
		# 完全無框、無格子：以手繪水墨暈染筆觸與墨點呈現
		var ink_alpha: float = 0.08 + 0.24 * _hover_amt
		if primary or _hover_amt > 0.05:
			# 層疊水墨揮毫筆跡（兩端收尖、中段飽滿）
			var steps: int = 24
			var pad_x: float = w * (0.08 - 0.04 * _hover_amt)
			var span: float = maxf(20.0, w - pad_x * 2.0)
			for i in steps:
				var u0: float = float(i) / float(steps)
				var u1: float = float(i + 1) / float(steps)
				var x0: float = pad_x + span * u0
				var x1: float = pad_x + span * u1
				var env: float = sin(u0 * PI)
				var wave0: float = sin(u0 * 7.5 + float(_seed_val) * 1.7) * 4.0
				var wave1: float = sin(u1 * 7.5 + float(_seed_val) * 1.7) * 4.0
				var thick: float = (h * (0.34 if primary else 0.26)) * env * (0.65 + 0.35 * _hover_amt)
				var col: Color = Color(0.10, 0.10, 0.13, ink_alpha * env)
				draw_line(Vector2(x0, cy + wave0), Vector2(x1, cy + wave1), col, maxf(2.0, thick))
			# 下緣飛白枯筆提勢
			var line_y: float = h * 0.84
			var lx0: float = pad_x + span * 0.12
			var lx1: float = pad_x + span * 0.88
			var brush_col: Color = Color(0.68, 0.14, 0.11, 0.35 + 0.55 * _hover_amt) if (selected or _hover_amt > 0.55) else Color(0.12, 0.12, 0.14, 0.28 + 0.30 * _hover_amt)
			draw_line(Vector2(lx0, line_y), Vector2(lx1, line_y - 3.0), brush_col, 4.5 if primary else 3.2)
			draw_line(Vector2(lx0 + 24.0, line_y + 5.0), Vector2(lx1 - 36.0, line_y + 3.0), Color(brush_col.r, brush_col.g, brush_col.b, brush_col.a * 0.45), 2.0)
			# 墨點飛濺
			var dot_a: float = 0.22 + 0.55 * _hover_amt
			draw_circle(Vector2(lx0 - 16.0, line_y - 6.0), 4.5 if primary else 3.2, Color(0.12, 0.12, 0.15, dot_a))
			draw_circle(Vector2(lx1 + 14.0, line_y - 8.0), 3.5 if primary else 2.5, Color(0.12, 0.12, 0.15, dot_a * 0.8))
			if selected or _hover_amt > 0.55:
				# 朱紅小印記（取代方框高亮）
				var pulse: float = 0.85 + 0.15 * sin(_t * 4.0)
				for side in [-1.0, 1.0]:      # 左右各一點，選取時文字看起來仍在正中
					draw_circle(Vector2(w * 0.5 + side * (w * 0.5 - pad_x - 12.0), cy - 4.0), 9.0 if primary else 6.5, Color(0.74, 0.14, 0.11, 0.88 * pulse))


var _t: float = 0.0
var _seal: Control
var _diff_btns: Array[InkBrushButton] = []

func _ready() -> void:
	UiKit.center_design(self)
	UiKit.paper_background(self)
	add_child(ScrollingLandscape.new(28.0))
	AudioManager.play_bgm("bgm_title")
	AudioManager.play_ambience("")

	var fx := InkLandscapeFx.new()
	add_child(fx)

	# 底部極淡宣紙霧氣（讓書法大字更突出，但完全不遮山水）
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(0.95, 0.93, 0.88, 0.0), Color(0.95, 0.93, 0.88, 0.22), Color(0.95, 0.93, 0.88, 0.36)])
	grad.offsets = PackedFloat32Array([0.0, 0.58, 1.0])
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.fill_from = Vector2(0.5, 0.0)
	gtex.fill_to = Vector2(0.5, 1.0)
	var mist := TextureRect.new()
	mist.texture = gtex
	mist.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mist.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(mist)
	UiKit.cover_viewport(mist)

	# 所有項目都以畫面正中央（x = 960）對齊
	var title_lbl: Label = _centered(UiKit.styled_label("水墨群俠傳", 176, Color(0.07, 0.07, 0.09), Color(0.97, 0.95, 0.90, 0.96), 10, true), 62.0, 220.0)
	# 朱紅墨印貼在標題右上角，不影響標題置中
	var title_w: float = UiKit.brush_font().get_string_size(title_lbl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 176).x
	_seal = Control.new()
	_seal.position = Vector2(960.0 + title_w * 0.5 + 16.0, 92.0)
	_seal.size = Vector2(78, 78)
	var seal_bg := Panel.new()
	seal_bg.size = Vector2(78, 78)
	var ssb := StyleBoxFlat.new()
	ssb.bg_color = Color(0.72, 0.14, 0.12, 0.92)
	ssb.border_color = Color(0.96, 0.91, 0.84, 0.85)
	ssb.set_border_width_all(3)
	ssb.set_corner_radius_all(12)
	seal_bg.add_theme_stylebox_override("panel", ssb)
	_seal.add_child(seal_bg)
	var seal_txt: Label = UiKit.styled_label("墨", 46, Color(0.98, 0.95, 0.90), Color(0.35, 0.05, 0.04, 0.8), 2, true)
	seal_txt.size = Vector2(78, 78)
	seal_txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	seal_txt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_seal.add_child(seal_txt)
	add_child(_seal)
	_centered(UiKit.styled_label("六俠尋硯・橫向水墨動作", 44, Color(0.14, 0.14, 0.16), Color(0.97, 0.95, 0.90, 0.96), 7, false), 284.0, 60.0)

	# 主選單：每個按鈕同寬、同一條中線
	var web: bool = OS.has_feature("web")
	var items: Array = []
	if SaveGame.has_progress:
		var sv: Dictionary = SaveGame.slots[SaveGame.AUTO]
		var hero: String = ""
		for c in GameData.characters:
			if String(c["id"]) == sv["hero"]:
				hero = String(c["name"])
		items.append(["繼續第 %d 關・%s" % [int(sv["stage"]), hero], _on_continue])
	items.append(["重新開始" if SaveGame.has_progress else "開始闖關", _on_new_game])
	items.append(["讀取進度", _on_load])          # 沒有存檔時也要看得到，換新手機才能匯入
	if not web:
		items.append(["雙人連線", _on_coop])     # 瀏覽器不能開區網房間
	var gap: float = 104.0 if items.size() >= 4 else 118.0
	var y: float = 376.0 + (4.0 - float(items.size())) * (30.0 if items.size() > 1 else 44.0)
	var first: InkBrushButton = null
	for i in items.size():
		var b := InkBrushButton.new()
		b.setup(items[i][0], 76 if i == 0 else 62, i == 0, 1 + i)
		b.size = Vector2(900, 98)
		b.position = Vector2(960.0 - 450.0, y + gap * float(i))
		b.pressed.connect(items[i][1])
		add_child(b)
		if first == null:
			first = b

	# 難度：標題一行、四個選項一行，選項等寬
	_centered(UiKit.styled_label("江湖難度", 36, Color(0.16, 0.14, 0.12), Color(0.97, 0.95, 0.90, 0.95), 6, true), 826.0, 48.0)
	var pairs: Array = [["初入江湖", "easy"], ["俠客行", "normal"], ["宗師境", "master"], ["修羅道", "shura"]]
	var cell: float = 256.0
	for idx in pairs.size():
		var path: String = "res://src/resources/difficulties/%s.tres" % pairs[idx][1]
		var db := InkBrushButton.new()
		db.setup(pairs[idx][0], 46, false, 10 + idx)
		db.size = Vector2(cell - 16.0, 78)
		db.position = Vector2(960.0 + (float(idx) - 2.0) * cell + 8.0, 874.0)
		db.selected = (GameData.difficulty_path == path)
		db.pressed.connect(func() -> void:
			GameData.difficulty_path = path
			for other in _diff_btns:
				other.selected = (other == db))
		_diff_btns.append(db)
		add_child(db)

	# 設定固定貼著螢幕右上角
	_set_btn = InkBrushButton.new()
	_set_btn.setup("設定", 44, false, 20)
	_set_btn.size = Vector2(160, 76)
	_set_btn.pressed.connect(func() -> void: add_child(SettingsPanel.new(false)))
	add_child(_set_btn)
	_pin_corner()
	get_viewport().size_changed.connect(_pin_corner)
	SafeArea.changed.connect(_pin_corner)
	first.grab_focus()

var _set_btn: InkBrushButton

func _exit_tree() -> void:
	if get_viewport().size_changed.is_connected(_pin_corner):
		get_viewport().size_changed.disconnect(_pin_corner)

func _pin_corner() -> void:
	var vp: Vector2 = get_viewport_rect().size
	_set_btn.position = Vector2(960.0 + vp.x * 0.5 - 170.0 - maxf(20.0, SafeArea.right), 540.0 - vp.y * 0.5 + maxf(30.0, SafeArea.top))

func _centered(l: Label, y: float, h: float) -> Label:
	l.position = Vector2(0, y)
	l.size = Vector2(1920, h)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l

func _on_continue() -> void:
	_load_slot(SaveGame.AUTO)

func _load_slot(slot: String) -> void:
	NetworkManager.leave()
	var next: String = SaveGame.restore(slot)
	if next != "":
		get_tree().change_scene_to_file(next)

func _on_new_game() -> void:
	NetworkManager.leave()
	GameData.reset_run()
	Engine.set_meta("story_mode", "prologue")   # 每次都從序章、選角開始
	get_tree().change_scene_to_file("res://scenes/story.tscn")

func _on_load() -> void:
	var p := SavePanel.new(false)
	p.load_requested.connect(_load_slot)
	p.closed.connect(func() -> void: get_tree().reload_current_scene.call_deferred())     # 存檔可能被刪除或匯入，重整選單
	add_child(p)

func _on_coop() -> void:
	GameData.reset_run()
	get_tree().change_scene_to_file("res://scenes/lobby.tscn")

func _process(delta: float) -> void:
	_t += delta
	_seal.modulate.a = 0.86 + 0.14 * sin(_t * 2.2)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if not OS.has_feature("web"):
			get_tree().quit()
