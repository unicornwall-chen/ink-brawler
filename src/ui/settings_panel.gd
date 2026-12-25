class_name SettingsPanel
extends CanvasLayer
## 暫停與設定共用面板。關卡中開啟時顯示繼續、重來、回標題；標題畫面只顯示音量。

signal closed()
signal restart_requested()
signal quit_requested()
signal save_requested()

var in_stage: bool = true
var _root: Control

func _init(stage_mode: bool = true) -> void:
	in_stage = stage_mode
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS

func _ready() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.04, 0.06, 0.62)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	var card := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.96, 0.94, 0.88, 0.97)
	sb.border_color = Color(0.2, 0.2, 0.22)
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(16)
	sb.content_margin_left = 70
	sb.content_margin_right = 70
	sb.content_margin_top = 40
	sb.content_margin_bottom = 44
	card.add_theme_stylebox_override("panel", sb)
	center.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	card.add_child(box)
	var title: Label = UiKit.label("暫停" if in_stage else "設定", 72)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	_slider(box, "音樂", SaveGame.music_volume, func(v: float) -> void: SaveGame.set_volumes(v, SaveGame.sfx_volume, SaveGame.voice_volume))
	var s: HSlider = _slider(box, "音效", SaveGame.sfx_volume, func(v: float) -> void: SaveGame.set_volumes(SaveGame.music_volume, v, SaveGame.voice_volume))
	s.drag_ended.connect(func(_c: bool) -> void: AudioManager.sfx("hit"))
	var vs: HSlider = _slider(box, "語音", SaveGame.voice_volume, func(v: float) -> void: SaveGame.set_volumes(SaveGame.music_volume, SaveGame.sfx_volume, v))
	vs.drag_ended.connect(func(_c: bool) -> void: AudioManager.voice(self, String(GameData.current_character()["id"]) + "_atk", 0.1, true))
	var ok: Button = _button(box, "繼續遊戲" if in_stage else "完成", close)
	if in_stage:
		_button(box, "存檔／讀檔", func() -> void: save_requested.emit())
		_button(box, "重新挑戰本關", func() -> void: restart_requested.emit())
		_button(box, "回到標題", func() -> void: quit_requested.emit())
	else:
		var credit: Label = UiKit.label("配樂音色：FluidR3 GM（CC BY 3.0）　語音：Kokoro TTS（Apache 2.0）", 26, Color(0.35, 0.33, 0.30))
		credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(credit)
	ok.grab_focus()

func _button(box: VBoxContainer, text: String, cb: Callable) -> Button:
	var b: Button = UiKit.button(text, 42)
	b.custom_minimum_size = Vector2(620, 84)
	b.pressed.connect(cb)
	box.add_child(b)
	return b

func _slider(box: VBoxContainer, text: String, value: float, cb: Callable) -> HSlider:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 28)
	box.add_child(row)
	row.add_child(UiKit.label(text, 44))
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = value
	s.custom_minimum_size = Vector2(420, 72)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var knob: Texture2D = _knob_texture()
	for k in ["grabber", "grabber_highlight", "grabber_disabled"]:
		s.add_theme_icon_override(k, knob)
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.15, 0.15, 0.18, 0.35)
	track.set_corner_radius_all(7)
	track.content_margin_top = 7
	track.content_margin_bottom = 7
	var fill: StyleBoxFlat = track.duplicate()
	fill.bg_color = Color(0.68, 0.15, 0.12, 0.95)
	s.add_theme_stylebox_override("slider", track)
	s.add_theme_stylebox_override("grabber_area", fill)
	s.add_theme_stylebox_override("grabber_area_highlight", fill)
	row.add_child(s)
	var num: Label = UiKit.label("%d" % roundi(value * 100.0), 40)
	num.custom_minimum_size = Vector2(80, 0)
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(num)
	s.value_changed.connect(func(v: float) -> void:
		num.text = "%d" % roundi(v * 100.0)
		cb.call(v))
	return s

static func _knob_texture() -> Texture2D:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.12, 0.12, 0.15), Color(0.12, 0.12, 0.15), Color(0.92, 0.80, 0.52), Color(0.92, 0.80, 0.52, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.70, 0.76, 0.98])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 60
	t.height = 60
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t

func close() -> void:
	SaveGame.save_file()
	closed.emit()
	queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_inside_tree():
		close()
