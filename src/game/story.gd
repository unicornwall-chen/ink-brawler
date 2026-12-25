extends Control
## 劇情對話：序章、關卡前、關卡後。點擊或按任意鍵前進。

var lines: Array = []
var index: int = 0
var next_scene: String = ""
var speaker: Label
var text: Label
var heading: Label
var portrait: TextureRect
var _portrait_clip: Control
var _stones: HBoxContainer
var bg: TextureRect
var _scene_tex: Texture2D
var panel: Panel
var hint: Label
var _full_art: bool = true
var _floor_y: float = 750.0       # 對話框上緣，立繪站在這條線上
var _left_x: float = 70.0

func _ready() -> void:
	UiKit.center_design(self)
	UiKit.paper_background(self)
	AudioManager.play_bgm("bgm_story", 1.2)
	AudioManager.play_ambience("")
	var mode: String = get_meta_mode()
	var si: int = GameData.stage_index
	match mode:
		"prologue":
			lines = GameData.resolve_lines(GameData.prologue)
			next_scene = "res://scenes/select.tscn"
		"intro":
			lines = GameData.resolve_lines(GameData.stages[si]["intro"])
			next_scene = "res://scenes/stage.tscn"
			if not NetworkManager.is_online():
				SaveGame.store_progress()
		_:
			lines = GameData.resolve_lines(GameData.stages[si]["outro"])
			next_scene = "res://scenes/story.tscn" if si + 1 < GameData.stages.size() else "res://scenes/ending.tscn"
	bg = TextureRect.new()
	bg.texture = load("res://assets/bg/stage_%02d.jpg" % (clampi(si, 0, 9) + 1))
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(1, 1, 1, 0.7)
	add_child(bg)
	UiKit.cover_viewport(bg)
	heading = UiKit.styled_label("序章" if mode == "prologue" else String(GameData.stages[si]["name"]), 60, Color(0.08, 0.08, 0.10), Color(0.97, 0.95, 0.90, 0.95), 9, true)
	add_child(heading)
	portrait = TextureRect.new()
	portrait.name = "Portrait"
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 立繪超過對話框的部分裁掉，鞋子才不會從框底下露出來
	_portrait_clip = Control.new()
	_portrait_clip.clip_contents = true
	_portrait_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_portrait_clip)
	_portrait_clip.add_child(portrait)
	_stones = HBoxContainer.new()
	_stones.alignment = BoxContainer.ALIGNMENT_CENTER
	_stones.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stones.add_theme_constant_override("separation", 18)
	add_child(_stones)
	panel = Panel.new()
	# 對話框是一幅卷軸：左右木軸固定寬度，中間宣紙拉長
	var sb: StyleBoxTexture = StyleBoxTexture.new()
	sb.texture = load("res://assets/ui/scroll.png")
	sb.texture_margin_left = 86.0
	sb.texture_margin_right = 86.0
	sb.texture_margin_top = 78.0
	sb.texture_margin_bottom = 78.0
	sb.expand_margin_left = 26.0
	sb.expand_margin_right = 26.0
	sb.expand_margin_top = 40.0
	sb.expand_margin_bottom = 40.0
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)
	speaker = UiKit.label("", 48, Color(0.45, 0.12, 0.1))
	add_child(speaker)
	text = UiKit.label("", 52)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(text)
	hint = UiKit.label("點擊畫面繼續 ▼", 36, Color(0.3, 0.3, 0.3))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(hint)
	_layout()
	get_viewport().size_changed.connect(_layout)
	SafeArea.changed.connect(_layout)
	_show()

func _exit_tree() -> void:
	if get_viewport().size_changed.is_connected(_layout):
		get_viewport().size_changed.disconnect(_layout)

## 對話框貼著螢幕下緣、撐滿寬度，並讓開瀏海與手勢列。
func _layout() -> void:
	var vp: Vector2 = get_viewport_rect().size
	var o: Vector2 = (vp - Vector2(1920, 1080)) * 0.5      # 設計座標與螢幕座標的差
	var side: float = maxf(70.0, maxf(SafeArea.left, SafeArea.right) + 24.0)
	var w: float = minf(vp.x - side * 2.0, 2200.0)
	var x: float = (vp.x - w) * 0.5
	var y: float = vp.y - maxf(40.0, SafeArea.bottom + 14.0) - 290.0
	heading.position = Vector2(maxf(side, 40.0), maxf(36.0, SafeArea.top + 10.0)) - o
	panel.position = Vector2(x, y) - o
	panel.size = Vector2(w, 290)
	speaker.position = Vector2(x + 92.0, y + 32.0) - o
	text.position = Vector2(x + 92.0, y + 104.0) - o
	text.size = Vector2(w - 168.0, 140)
	hint.position = Vector2(x + w - 480.0, y + 208.0) - o
	hint.size = Vector2(400, 48)
	_floor_y = y - o.y
	_left_x = x - o.x
	_place_portrait()

func get_meta_mode() -> String:
	if Engine.has_meta("story_mode"):
		return String(Engine.get_meta("story_mode"))
	return "prologue"

func _show() -> void:
	if index >= lines.size():
		_advance_scene()
		return
	var l: Array = lines[index]
	speaker.text = String(l[0])
	text.text = String(l[1])
	if not _show_cg():
		_show_portrait(String(l[0]))
		_show_stones(String(l[1]))

## 顯示目前說話者的立繪；旁白時不顯示。
func _show_portrait(who: String) -> void:
	var path: String = GameData.portrait_path(who)
	portrait.visible = path != "" and ResourceLoader.exists(path)
	if not portrait.visible:
		return
	portrait.texture = load(path)
	_full_art = path.ends_with("_full.png")
	_place_portrait()

func _place_portrait() -> void:
	portrait.size = Vector2(720, 960) if _full_art else Vector2(720, 720)
	var up: float = 630.0 if _full_art else 670.0
	_portrait_clip.position = Vector2(_left_x + 20.0, _floor_y - up)
	_portrait_clip.size = Vector2(720.0, up + 150.0)
	portrait.position = Vector2.ZERO

func _advance_scene() -> void:
	var mode: String = get_meta_mode()
	if mode == "outro":
		GameData.stage_index += 1
		if GameData.stage_index < GameData.stages.size():
			Engine.set_meta("story_mode", "intro")
		get_tree().change_scene_to_file(next_scene)
		return
	if mode == "intro":
		get_tree().change_scene_to_file("res://scenes/stage.tscn")
		return
	Engine.set_meta("story_mode", "intro")
	get_tree().change_scene_to_file("res://scenes/select.tscn")

var _last_tap_ms: int = -1000

func _input(event: InputEvent) -> void:
	# 觸控和滑鼠會互相模擬出第二個事件，只認原始那一個，否則點一下會跳兩句
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	var go: bool = false
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		go = true
	elif event is InputEventScreenTouch and event.pressed:
		# iPhone 瀏覽器的手指編號不是從 0 開始，不能用編號判斷；改用時間擋掉兩指同時點
		go = Time.get_ticks_msec() - _last_tap_ms > 150
		_last_tap_ms = Time.get_ticks_msec()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode != KEY_ESCAPE:
		go = true
	if go:
		AudioManager.sfx("page")
		get_viewport().set_input_as_handled()
		index += 1
		_show()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().change_scene_to_file("res://scenes/title.tscn")

## 拿到五色硯的台詞，把硯台圖秀出來：第九關五方都到齊。
func _show_stones(line: String) -> void:
	for c in _stones.get_children():
		_stones.remove_child(c)
		c.queue_free()
	if get_meta_mode() != "outro" or GameData.stage_index < 8 or not line.contains("五色硯"):
		return
	var names: Array = ["yellow", "green", "white", "red", "black"]
	var px: float = 190.0
	for n in names:
		var t := TextureRect.new()
		t.texture = load("res://assets/items/inkstone_%s.png" % n)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.custom_minimum_size = Vector2(px, px)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_stones.add_child(t)
	var w: float = px * float(names.size()) + 18.0 * float(names.size() - 1)
	_stones.size = Vector2(w, px)
	_stones.position = Vector2(1290.0 - w * 0.5, _floor_y - px - 120.0)

## 這一句要不要換成過場插圖。有插圖時不放立繪，圖才看得完整。
func _cg_name() -> String:
	var si: int = GameData.stage_index
	match get_meta_mode():
		"prologue":
			return "cg_prologue"
		"outro":
			match si:
				1: return "cg_bridge"
				5: return "cg_empty"
				7: return "cg_rescue" if index == 0 and GameData.hero_name() != "紅袖" else ""      # 圖裡獲救的是紅袖
				9: return "cg_face" if index == 0 else "cg_umbrella"
	return ""

func _show_cg() -> bool:
	var n: String = _cg_name()
	if _scene_tex == null:
		_scene_tex = bg.texture
	bg.texture = _scene_tex if n == "" else load("res://assets/art/story/%s.jpg" % n)
	bg.modulate = Color(1, 1, 1, 0.7) if n == "" else Color.WHITE
	if n != "":
		portrait.visible = false
		_show_stones("")
	return n != ""
