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
		var w: float = size.x
		var h: float = size.y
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
				draw_circle(Vector2(pad_x + 12.0, cy - 4.0), 9.0 if primary else 6.5, Color(0.74, 0.14, 0.11, 0.88 * pulse))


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

	# 中央水墨毛筆書法標題（無角色遮擋，完整呈現動態山水）
	var title_lbl: Label = UiKit.styled_label("水墨群俠傳", 184, Color(0.07, 0.07, 0.09), Color(0.97, 0.95, 0.90, 0.96), 10, true)
	title_lbl.position = Vector2(320, 95)
	title_lbl.size = Vector2(1280, 230)
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title_lbl)

	# 朱紅墨印（不規則圓潤印感，非方框按鈕）
	_seal = Control.new()
	_seal.position = Vector2(1385, 138)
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

	var sub: Label = UiKit.styled_label("六俠尋硯・橫向水墨動作", 46, Color(0.14, 0.14, 0.16), Color(0.97, 0.95, 0.90, 0.96), 7, false)
	sub.position = Vector2(460, 322)
	sub.size = Vector2(1000, 64)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(sub)

	# 放大、無框、全水墨筆觸主選單
	var menu := VBoxContainer.new()
	menu.position = Vector2(460, 445)
	menu.size = Vector2(1000, 420)
	menu.add_theme_constant_override("separation", 26)
	menu.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(menu)

	if SaveGame.has_progress:
		var hero: String = ""
		for c in GameData.characters:
			if String(c["id"]) == SaveGame.hero_id:
				hero = String(c["name"])
		var cont_btn := InkBrushButton.new()
		cont_btn.setup("繼續第 %d 關・%s" % [SaveGame.stage_index + 1, hero], 76, true, 5)
		cont_btn.custom_minimum_size = Vector2(760, 112)
		cont_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cont_btn.pressed.connect(func() -> void:
			NetworkManager.leave()
			SaveGame.restore_progress()
			Engine.set_meta("story_mode", "intro")
			get_tree().change_scene_to_file("res://scenes/story.tscn"))
		menu.add_child(cont_btn)
		menu.position.y = 400
		menu.add_theme_constant_override("separation", 14)

	var start_btn := InkBrushButton.new()
	start_btn.setup("重新開始" if SaveGame.has_progress else "開始闖關", 72 if SaveGame.has_progress else 92, not SaveGame.has_progress, 1)
	start_btn.custom_minimum_size = Vector2(580, 104 if SaveGame.has_progress else 128)
	start_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start_btn.pressed.connect(func() -> void:
		NetworkManager.leave()
		GameData.reset_run()
		Engine.set_meta("story_mode", "prologue")   # 每次都從序章、選角開始
		get_tree().change_scene_to_file("res://scenes/story.tscn"))
	menu.add_child(start_btn)

	var coop_btn := InkBrushButton.new()
	coop_btn.setup("雙人連線", 72, false, 2)
	coop_btn.custom_minimum_size = Vector2(500, 104)
	coop_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	coop_btn.pressed.connect(func() -> void:
		GameData.reset_run()
		get_tree().change_scene_to_file("res://scenes/lobby.tscn"))
	menu.add_child(coop_btn)
	coop_btn.visible = not OS.has_feature("web")     # 瀏覽器不能開區網房間

	# 難度列（純字體與水墨底韻，無任何格子外框）
	var diff_row := HBoxContainer.new()
	diff_row.alignment = BoxContainer.ALIGNMENT_CENTER
	diff_row.add_theme_constant_override("separation", 34)
	menu.add_child(diff_row)

	var dl: Label = UiKit.styled_label("江湖難度：", 42, Color(0.16, 0.14, 0.12), Color(0.97, 0.95, 0.90, 0.95), 6, true)
	diff_row.add_child(dl)

	var pairs: Array = [["初入江湖", "easy"], ["俠客行", "normal"], ["宗師境", "master"], ["修羅道", "shura"]]
	for idx in pairs.size():
		var pair: Array = pairs[idx]
		var path: String = "res://src/resources/difficulties/%s.tres" % pair[1]
		var db := InkBrushButton.new()
		db.setup(pair[0], 48, false, 10 + idx)
		db.custom_minimum_size = Vector2(215, 76)
		db.selected = (GameData.difficulty_path == path)
		db.pressed.connect(func() -> void:
			GameData.difficulty_path = path
			for other in _diff_btns:
				other.selected = (other == db))
		_diff_btns.append(db)
		diff_row.add_child(db)

	var set_btn := InkBrushButton.new()
	set_btn.setup("設定", 44, false, 20)
	set_btn.position = Vector2(1720, 40)
	set_btn.size = Vector2(160, 76)
	set_btn.pressed.connect(func() -> void: add_child(SettingsPanel.new(false)))
	add_child(set_btn)

	(menu.get_child(0) as Control).grab_focus()

func _process(delta: float) -> void:
	_t += delta
	_seal.modulate.a = 0.86 + 0.14 * sin(_t * 2.2)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if not OS.has_feature("web"):
			get_tree().quit()
