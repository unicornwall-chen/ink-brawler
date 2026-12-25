extends Control

func _ready() -> void:
	UiKit.center_design(self)
	UiKit.paper_background(self)
	AudioManager.play_bgm("bgm_ending", 1.5)
	AudioManager.play_ambience("")
	SaveGame.finish_run()
	var bg: TextureRect = TextureRect.new()
	bg.texture = load("res://assets/art/story/ending_group_photo.jpg")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(bg)
	UiKit.cover_viewport(bg)
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.06, 0.06, 0.08, 0.68)
	shade.position = Vector2(-1200, 740)
	shade.size = Vector2(4320, 1000)
	add_child(shade)
	var t: Label = UiKit.label("感謝遊玩", 96, Color(0.96, 0.93, 0.86))
	t.position = Vector2(0, 760)
	t.size = Vector2(1920, 110)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(t)
	var s: Label = UiKit.label("使用角色：%s　　得分：%d　　最高分：%d" % [GameData.current_character()["name"], GameData.score, SaveGame.best_score], 42, Color(0.92, 0.89, 0.82))
	s.position = Vector2(0, 880)
	s.size = Vector2(1920, 60)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(s)
	var b: Button = UiKit.button("回到標題")
	b.position = Vector2(780, 960)
	b.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/title.tscn"))
	add_child(b)
	var credit: Label = UiKit.label("配樂音色：FluidR3 GM（Frank Wen，CC BY 3.0）　語音：Kokoro TTS（Apache 2.0）", 24, Color(0.78, 0.75, 0.68))
	credit.position = Vector2(1000, 1036)
	credit.size = Vector2(890, 34)
	credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(credit)
	b.grab_focus()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().change_scene_to_file("res://scenes/title.tscn")
