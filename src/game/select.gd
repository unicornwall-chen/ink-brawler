extends Control
## 角色選擇：單一大畫面全身立繪（高透明介紹層 + 角色動態呼吸與招式預覽）。

class HeroAuraFx extends Control:
	var t: float = 0.0
	var specks: Array[Vector4] = []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)
		var rng := RandomNumberGenerator.new()
		rng.seed = 88421
		for i in 28:
			specks.append(Vector4(rng.randf_range(160.0, 820.0), rng.randf_range(120.0, 980.0), rng.randf_range(3.0, 9.0), rng.randf_range(18.0, 48.0)))

	func _process(delta: float) -> void:
		t += delta
		for i in specks.size():
			var s: Vector4 = specks[i]
			s.y -= s.w * delta
			s.x += sin(t * 1.6 + float(i)) * 14.0 * delta
			if s.y < 80.0:
				s.y = 990.0
			specks[i] = s
		queue_redraw()

	func _draw() -> void:
		for i in specks.size():
			var s: Vector4 = specks[i]
			var a: float = 0.14 + 0.10 * sin(t * 2.0 + float(i))
			draw_circle(Vector2(s.x, s.y), s.z, Color(0.14, 0.16, 0.20, a))

var cursor: int = 0
var _t: float = 0.0
var _hero_img: TextureRect
var _action_preview: TextureRect
var _action_poses: Array[String] = ["walk1", "walk2", "walk3", "walk4", "walk5", "walk6", "walk7", "walk8", "walk1", "walk2", "walk3", "walk4", "walk5", "walk6", "walk7", "walk8", "idle", "atk1", "atk2", "atk3", "atk4", "skill", "ult"]
var _action_cache: Dictionary = {}
var _action_timer: float = 0.0
var _action_idx: int = 0
var _name_lbl: Label
var _title_lbl: Label
var _desc_lbl: Label
var _skills_lbl: Label
var _hp_bar: ProgressBar
var _atk_bar: ProgressBar
var _spd_bar: ProgressBar
var _tabs: Array[Button] = []
var _slide_tw: Tween

func _ready() -> void:
	UiKit.center_design(self)
	UiKit.paper_background(self)
	add_child(ScrollingLandscape.new(16.0))
	AudioManager.play_bgm("bgm_title")

	# 飄動水墨靈氣粒子
	var aura := HeroAuraFx.new()
	add_child(aura)

	# 右側高透明柔光漸層（讓背後流動山水清楚透出）
	var grad := Gradient.new()
	grad.set_color(0, Color(0.97, 0.95, 0.90, 0.0))
	grad.set_color(1, Color(0.97, 0.95, 0.90, 0.36))
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.width = 256
	gtex.height = 16
	gtex.fill_from = Vector2(0.0, 0.5)
	gtex.fill_to = Vector2(1.0, 0.5)
	var wash := TextureRect.new()
	wash.texture = gtex
	wash.position = Vector2(820, 0)
	wash.size = Vector2(1100.0 + maxf(0.0, get_viewport_rect().size.x - 1920.0) * 0.5, 1080)
	wash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wash.stretch_mode = TextureRect.STRETCH_SCALE
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wash)

	var header: Label = UiKit.styled_label("選擇俠士", 58, Color(0.10, 0.10, 0.12), Color(0.98, 0.96, 0.91, 0.92), 6, true)
	header.position = Vector2(72, 32)
	add_child(header)

	# 左側超大全身比例立繪（含動態呼吸與微幅搖曳）
	_hero_img = TextureRect.new()
	_hero_img.position = Vector2(115, 48)
	_hero_img.size = Vector2(740, 960)
	_hero_img.pivot_offset = Vector2(370, 920)
	_hero_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_hero_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hero_img)

	# 實機招式動態預覽（角色在畫面中持續演練移動與出招）
	var preview_shadow := Panel.new()
	preview_shadow.position = Vector2(710, 932)
	preview_shadow.size = Vector2(170, 32)
	var pssb := StyleBoxFlat.new()
	pssb.bg_color = Color(0.08, 0.08, 0.10, 0.35)
	pssb.set_corner_radius_all(16)
	preview_shadow.add_theme_stylebox_override("panel", pssb)
	preview_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(preview_shadow)

	_action_preview = TextureRect.new()
	_action_preview.position = Vector2(670, 690)
	_action_preview.size = Vector2(260, 260)
	_action_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_action_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_action_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_action_preview)

	# 左右切換箭頭
	var prev_btn: Button = UiKit.button("◀", 38)
	prev_btn.custom_minimum_size = Vector2(92, 140)
	prev_btn.size = Vector2(92, 140)
	prev_btn.position = Vector2(16, 464)
	prev_btn.pressed.connect(func() -> void: _step(-1))
	add_child(prev_btn)

	var next_btn: Button = UiKit.button("▶", 38)
	next_btn.custom_minimum_size = Vector2(92, 140)
	next_btn.size = Vector2(92, 140)
	next_btn.position = Vector2(1812, 464)
	next_btn.pressed.connect(func() -> void: _step(1))
	add_child(next_btn)

	# 右側高透開放式角色資訊（所有文字加上宣紙白邊確保在透出山水上清晰）
	_name_lbl = UiKit.styled_label("", 120, Color(0.08, 0.08, 0.10), Color(0.98, 0.96, 0.91, 0.95), 7, true)
	_name_lbl.position = Vector2(990, 90)
	_name_lbl.size = Vector2(760, 145)
	add_child(_name_lbl)

	_title_lbl = UiKit.styled_label("", 40, Color(0.66, 0.14, 0.10), Color(0.98, 0.96, 0.91, 0.95), 5, false)
	_title_lbl.position = Vector2(996, 236)
	_title_lbl.size = Vector2(760, 56)
	add_child(_title_lbl)

	_desc_lbl = UiKit.styled_label("", 38, Color(0.12, 0.12, 0.14), Color(0.98, 0.96, 0.91, 0.95), 5, false)
	_desc_lbl.position = Vector2(996, 300)
	_desc_lbl.size = Vector2(800, 140)
	_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_desc_lbl)

	_hp_bar = _stat_row("氣血", 455, Color(0.74, 0.16, 0.12))
	_atk_bar = _stat_row("攻勢", 525, Color(0.18, 0.18, 0.22))
	_spd_bar = _stat_row("身法", 595, Color(0.15, 0.42, 0.58))

	_skills_lbl = UiKit.styled_label("", 38, Color(0.12, 0.12, 0.14), Color(0.98, 0.96, 0.91, 0.95), 5, false)
	_skills_lbl.position = Vector2(996, 678)
	_skills_lbl.size = Vector2(820, 90)
	add_child(_skills_lbl)

	var ok: Button = UiKit.button("以此俠士出戰", 40)
	ok.position = Vector2(996, 792)
	ok.size = Vector2(420, 86)
	ok.custom_minimum_size = Vector2(420, 86)
	ok.set_meta("sound", "start")
	ok.pressed.connect(_confirm)
	add_child(ok)

	# 底部橫向俠士切換列
	var tab_row := HBoxContainer.new()
	tab_row.position = Vector2(990, 924)
	tab_row.size = Vector2(820, 74)
	tab_row.add_theme_constant_override("separation", 14)
	add_child(tab_row)
	for i in GameData.characters.size():
		var c: Dictionary = GameData.characters[i]
		var tb: Button = UiKit.button(String(c["name"]), 38)
		tb.custom_minimum_size = Vector2(124, 84)
		var idx: int = i
		tb.pressed.connect(func() -> void:
			cursor = idx
			_refresh(true))
		tab_row.add_child(tb)
		_tabs.append(tb)

	cursor = GameData.selected
	_refresh(false)

func _stat_row(title_txt: String, y: float, col: Color) -> ProgressBar:
	var l: Label = UiKit.styled_label(title_txt, 38, Color(0.12, 0.12, 0.14), Color(0.98, 0.96, 0.91, 0.95), 8, false)
	l.position = Vector2(996, y - 8)
	add_child(l)
	var p := ProgressBar.new()
	p.position = Vector2(1100, y + 4)
	p.size = Vector2(560, 30)
	p.show_percentage = false
	p.max_value = 100.0
	var fg := StyleBoxFlat.new()
	fg.bg_color = col
	fg.set_corner_radius_all(6)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.12, 0.12, 0.14, 0.28)
	bg.border_color = Color(0.98, 0.96, 0.90, 0.6)
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(6)
	p.add_theme_stylebox_override("fill", fg)
	p.add_theme_stylebox_override("background", bg)
	add_child(p)
	return p

func _step(dir: int) -> void:
	cursor = (cursor + dir + GameData.characters.size()) % GameData.characters.size()
	_refresh(true)

func _get_pose_tex(cid: String, pose: String) -> Texture2D:
	var key: String = "%s_%s" % [cid, pose]
	if not _action_cache.has(key):
		var path: String = "res://assets/chars/%s.png" % key
		if not ResourceLoader.exists(path):
			path = "res://assets/chars/%s_idle.png" % cid
		_action_cache[key] = load(path)
	return _action_cache[key]

func _refresh(animate: bool) -> void:
	var c: Dictionary = GameData.characters[cursor]
	var cid: String = String(c["id"])
	var full_path: String = "res://assets/chars/%s_full.png" % cid
	if ResourceLoader.exists(full_path):
		_hero_img.texture = load(full_path)
	else:
		_hero_img.texture = load("res://assets/chars/%s_portrait.png" % cid)
	_action_idx = 0
	_action_timer = 0.0
	_action_preview.texture = _get_pose_tex(cid, _action_poses[0])
	_name_lbl.text = String(c["name"])
	_title_lbl.text = String(c["title"])
	_desc_lbl.text = String(c["desc"])
	_hp_bar.value = clampf(float(c["hp"]) / 135.0 * 100.0, 20.0, 100.0)
	_atk_bar.value = clampf(float(c["dmg"]) / 1.35 * 100.0, 20.0, 100.0)
	_spd_bar.value = clampf(float(c["walk"]) / 420.0 * 100.0, 20.0, 100.0)
	_skills_lbl.text = "絕技：%s　｜　無雙：%s" % [c["skill"], c["ult"]]
	for i in _tabs.size():
		var sb := StyleBoxFlat.new()
		if i == cursor:
			sb.bg_color = Color(0.68, 0.15, 0.12, 0.94)
			sb.border_color = Color(0.95, 0.88, 0.72)
			sb.set_border_width_all(3)
		else:
			sb.bg_color = Color(0.16, 0.16, 0.19, 0.76)
			sb.border_color = Color(0.65, 0.60, 0.50, 0.6)
			sb.set_border_width_all(2)
		sb.set_corner_radius_all(8)
		_tabs[i].add_theme_stylebox_override("normal", sb)
	if animate:
		AudioManager.voice(null, cid + "_pick", 1.2, true)
		if _slide_tw and _slide_tw.is_valid():
			_slide_tw.kill()
		_hero_img.position.x = 65.0
		_hero_img.modulate.a = 0.25
		_slide_tw = create_tween().set_parallel(true)
		_slide_tw.tween_property(_hero_img, "position:x", 115.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_slide_tw.tween_property(_hero_img, "modulate:a", 1.0, 0.28)

func _process(delta: float) -> void:
	_t += delta
	# 全身立繪動態呼吸、微幅起伏與衣袂輕擺
	_hero_img.position.y = 48.0 + sin(_t * 1.9) * 8.0
	var breath: float = 1.0 + 0.016 * sin(_t * 1.9)
	_hero_img.scale = Vector2(1.0 + 0.006 * cos(_t * 1.3), breath)
	_hero_img.rotation = sin(_t * 1.1) * 0.012
	# 實機小人循環展示走位與出招動作
	_action_timer += delta
	# 走路 8 格要播得快，出招姿勢停久一點
	if _action_timer >= (0.09 if _action_poses[_action_idx].begins_with("walk") else 0.30):
		_action_timer = 0.0
		_action_idx = (_action_idx + 1) % _action_poses.size()
		var cid: String = String(GameData.characters[cursor]["id"])
		_action_preview.texture = _get_pose_tex(cid, _action_poses[_action_idx])

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_LEFT:
			_step(-1)
			AudioManager.sfx("ui_move")
		elif event.keycode == KEY_RIGHT:
			_step(1)
			AudioManager.sfx("ui_move")
		elif event.keycode == KEY_ENTER or event.keycode == KEY_SPACE:
			AudioManager.sfx("start")
			_confirm()

func _confirm() -> void:
	if is_queued_for_deletion() or not is_inside_tree():
		return
	GameData.selected = cursor
	AudioManager.voice(null, String(GameData.characters[cursor]["id"]) + "_pick", 1.2)
	Engine.set_meta("story_mode", "intro")
	get_tree().change_scene_to_file("res://scenes/story.tscn")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().change_scene_to_file("res://scenes/title.tscn")
