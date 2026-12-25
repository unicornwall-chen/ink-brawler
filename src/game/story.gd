extends Control
## 劇情對話：序章、關卡前、關卡後。點擊或按任意鍵前進。

var lines: Array = []
var index: int = 0
var next_scene: String = ""
var speaker: Label
var text: Label
var heading: Label
var portrait: TextureRect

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
	var bg: TextureRect = TextureRect.new()
	bg.texture = load("res://assets/bg/stage_%02d.jpg" % (clampi(si, 0, 9) + 1))
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(1, 1, 1, 0.7)
	add_child(bg)
	UiKit.cover_viewport(bg)
	heading = UiKit.label("序章" if mode == "prologue" else String(GameData.stages[si]["name"]), 56)
	heading.position = Vector2(80, 50)
	add_child(heading)
	portrait = TextureRect.new()
	portrait.name = "Portrait"
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(portrait)
	var panel: Panel = Panel.new()
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.96, 0.94, 0.88, 0.92)
	sb.border_color = Color(0.2, 0.2, 0.22)
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(12)
	panel.add_theme_stylebox_override("panel", sb)
	panel.position = Vector2(100, 760)
	panel.size = Vector2(1720, 270)
	add_child(panel)
	speaker = UiKit.label("", 44, Color(0.45, 0.12, 0.1))
	speaker.position = Vector2(140, 780)
	add_child(speaker)
	text = UiKit.label("", 46)
	text.position = Vector2(140, 860)
	text.size = Vector2(1640, 150)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(text)
	var hint: Label = UiKit.label("點擊畫面繼續 ▼", 30, Color(0.3, 0.3, 0.3))
	hint.position = Vector2(1560, 970)
	add_child(hint)
	_show()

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
	_show_portrait(String(l[0]))

## 顯示目前說話者的立繪；旁白時不顯示。
func _show_portrait(who: String) -> void:
	var path: String = GameData.portrait_path(who)
	portrait.visible = path != "" and ResourceLoader.exists(path)
	if not portrait.visible:
		return
	portrait.texture = load(path)
	if path.ends_with("_full.png"):
		portrait.position = Vector2(120, 130)
		portrait.size = Vector2(720, 960)
	else:
		portrait.position = Vector2(120, 90)
		portrait.size = Vector2(720, 720)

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
