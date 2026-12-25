extends Control
## 破關畫面：每位俠客有自己的後日談插圖。

const TITLES: Dictionary = {"qinglan": "最後一式", "tiebi": "名冊", "yanzi": "送到的信", "hongxiu": "跳完的舞", "xuanji": "一百零八下", "moying": "新的傘"}

func _ready() -> void:
	UiKit.center_design(self)
	UiKit.paper_background(self)
	AudioManager.play_bgm("bgm_ending", 1.5)
	AudioManager.play_ambience("")
	SaveGame.finish_run()
	var bg: TextureRect = TextureRect.new()
	bg.texture = load("res://assets/art/story/ed_%s.jpg" % GameData.current_character()["id"])
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(bg)
	UiKit.cover_viewport(bg)
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.06, 0.06, 0.08, 0.68)
	shade.position = Vector2(-1200, 726)
	shade.size = Vector2(4320, 1000)
	add_child(shade)
	var c: Dictionary = GameData.current_character()
	var name_lbl: Label = UiKit.styled_label("%s　%s" % [c["name"], TITLES.get(c["id"], "")], 64, Color(0.08, 0.08, 0.10), Color(0.97, 0.95, 0.90, 0.95), 10, true)
	name_lbl.position = Vector2(60, 40)
	add_child(name_lbl)
	# 先看自己的後日談，六秒後慢慢換成六俠並肩
	var group: TextureRect = TextureRect.new()
	group.texture = load("res://assets/art/story/ed_group.jpg")
	group.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	group.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	group.modulate.a = 0.0
	add_child(group)
	move_child(group, bg.get_index() + 1)
	UiKit.cover_viewport(group)
	var tw: Tween = create_tween()
	tw.tween_interval(6.0)
	tw.tween_property(group, "modulate:a", 1.0, 1.6)
	tw.parallel().tween_property(name_lbl, "modulate:a", 0.0, 0.8)
	var t: Label = UiKit.label("感謝遊玩", 96, Color(0.96, 0.93, 0.86))
	t.position = Vector2(0, 742)
	t.size = Vector2(1920, 110)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(t)
	var s: Label = UiKit.label("使用角色：%s　　得分：%d　　最高分：%d" % [GameData.current_character()["name"], GameData.score, SaveGame.best_score], 42, Color(0.92, 0.89, 0.82))
	s.position = Vector2(0, 852)
	s.size = Vector2(1920, 60)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(s)
	var b: Button = UiKit.button("回到標題")
	b.position = Vector2(780, 922)
	b.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/title.tscn"))
	add_child(b)
	var credit: Label = UiKit.label("配樂音色：FluidR3 GM（Frank Wen，CC BY 3.0）　語音：Kokoro TTS（Apache 2.0）", 26, Color(0.78, 0.75, 0.68))
	credit.position = Vector2(0, 1030)
	credit.size = Vector2(1920, 40)
	credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(credit)
	b.grab_focus()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().change_scene_to_file("res://scenes/title.tscn")
