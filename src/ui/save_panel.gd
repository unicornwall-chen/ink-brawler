class_name SavePanel
extends CanvasLayer
## 存檔、讀檔面板。關卡暫停時可存可讀；標題畫面只能讀，並可匯出、匯入整份存檔。

signal closed()
signal load_requested(slot: String)

var can_save: bool = false
var snapshot: Callable = Callable()     # 關卡提供目前進度
var _list: VBoxContainer
var _note: Label
var _armed: String = ""                 # 正在等第二次確認的動作

func _init(save_mode: bool = false, snap: Callable = Callable()) -> void:
	can_save = save_mode
	snapshot = snap
	layer = 70
	process_mode = Node.PROCESS_MODE_ALWAYS

func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.04, 0.06, 0.66)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var card := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.96, 0.94, 0.88, 0.98)
	sb.border_color = Color(0.2, 0.2, 0.22)
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(16)
	sb.content_margin_left = 44
	sb.content_margin_right = 44
	sb.content_margin_top = 26
	sb.content_margin_bottom = 30
	card.add_theme_stylebox_override("panel", sb)
	center.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	card.add_child(box)
	var title: Label = UiKit.label("存檔與讀檔" if can_save else "讀取進度", 60)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 12)
	box.add_child(_list)
	_note = UiKit.label("", 32, Color(0.62, 0.12, 0.10))
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.custom_minimum_size = Vector2(0, 44)
	box.add_child(_note)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	box.add_child(row)
	_small(row, "匯出檔案", 300, func() -> void: SaveGame.export_file(func(t: String) -> void: _say(t)))
	_small(row, "匯入檔案", 300, func() -> void: SaveGame.import_file(func(t: String) -> void:
		_say(t)
		_refresh()))
	_small(row, "關閉", 300, close, "ui_back")
	_refresh()

func _say(t: String) -> void:
	if is_instance_valid(_note):
		_note.text = t

func _small(parent: Control, text: String, w: float, cb: Callable, sound: String = "ui_ok") -> Button:
	var b: Button = UiKit.button(text, 36)
	b.custom_minimum_size = Vector2(w, 76)
	b.set_meta("sound", sound)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

func _refresh() -> void:
	for c in _list.get_children():
		c.queue_free()
	for slot in SaveGame.SLOTS:
		_list.add_child(_make_row(slot))

func _make_row(slot: String) -> PanelContainer:
	var used: bool = SaveGame.slots.has(slot)
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.13, 0.13, 0.16, 0.10 if used else 0.05)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	p.add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	p.add_child(row)
	var face := TextureRect.new()
	face.custom_minimum_size = Vector2(104, 104)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if used:
		face.texture = load("res://assets/chars/%s_portrait.png" % SaveGame.slots[slot]["hero"])
	row.add_child(face)
	var texts := VBoxContainer.new()
	texts.custom_minimum_size = Vector2(840, 0)
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 2)
	row.add_child(texts)
	var head: String = "自動存檔" if slot == SaveGame.AUTO else "存檔 " + slot
	texts.add_child(UiKit.label("%s　%s" % [head, SaveGame.describe(slot)], 38, Color(0.10, 0.10, 0.12) if used else Color(0.45, 0.43, 0.40)))
	if used:
		var s: Dictionary = SaveGame.slots[slot]
		var hero: String = ""
		for c in GameData.characters:
			if c["id"] == s["hero"]:
				hero = c["name"]
		var mins: int = int(s["play_sec"]) / 60
		texts.add_child(UiKit.label("%s・%s・%d 分・玩了 %d 分鐘・%s" % [hero, DIFF_NAMES.get(s["difficulty"], ""), int(s["score"]), mins, String(s["saved_at"]).replace("T", " ")], 32, Color(0.36, 0.33, 0.30)))
	if can_save and slot != SaveGame.AUTO:
		_small(row, "存入", 150, func() -> void: _try_save(slot))
	var lb: Button = _small(row, "讀取", 150, func() -> void: _try_load(slot))
	lb.disabled = not used
	lb.modulate.a = 1.0 if used else 0.35
	if slot != SaveGame.AUTO:
		var del: Button = _small(row, "刪除", 150, func() -> void: _try_erase(slot), "ui_back")
		del.disabled = not used
		del.modulate.a = 1.0 if used else 0.35
	else:
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(150 if not can_save else 324, 0)
		row.add_child(gap)
	return p

const DIFF_NAMES: Dictionary = {"easy": "初入江湖", "normal": "俠客行", "master": "宗師境", "shura": "修羅道"}

## 會蓋掉或刪掉東西的動作，要按第二次才做。
func _confirm(key: String, ask: String) -> bool:
	if _armed == key:
		_armed = ""
		return true
	_armed = key
	_say(ask)
	return false

func _try_save(slot: String) -> void:
	if SaveGame.slots.has(slot) and not _confirm("s" + slot, "存檔 %s 已有進度，再按一次「存入」就會蓋掉" % slot):
		return
	SaveGame.store(slot, snapshot.call() if snapshot.is_valid() else {})
	AudioManager.sfx("savegame")
	_say("已存到存檔 " + slot)
	_refresh()

func _try_load(slot: String) -> void:
	if can_save and not _confirm("l" + slot, "目前還沒存的進度會消失，再按一次「讀取」就會切換"):
		return
	load_requested.emit(slot)

func _try_erase(slot: String) -> void:
	if not _confirm("d" + slot, "再按一次「刪除」就會刪掉存檔 " + slot):
		return
	SaveGame.erase(slot)
	_say("已刪除存檔 " + slot)
	_refresh()

func close() -> void:
	closed.emit()
	queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_inside_tree():
		close()
