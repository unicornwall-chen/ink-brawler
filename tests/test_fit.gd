extends TestBase
## 各種手機比例：每個畫面都要鋪滿，按鈕和文字要避開瀏海與圓角。
## 加參數 shots 會把畫面存到 /tmp/fit（要用有視窗的方式跑）。

# 名稱、CSS 尺寸、瀏海等佔掉的左右下邊（CSS px）
const PHONES: Array = [
	["iphone_se", Vector2i(667, 375), 0, 0],
	["iphone_notch", Vector2i(844, 390), 47, 21],
	["iphone_island", Vector2i(932, 430), 59, 21],
	["iphone_safari_bar", Vector2i(844, 330), 47, 21],
	["android_20_9", Vector2i(915, 412), 30, 0],
	["ultra_22_9", Vector2i(960, 392), 36, 0],
	["fold_inner", Vector2i(1104, 884), 0, 0],
	["ipad", Vector2i(1024, 768), 0, 20],
]
var shots: bool = false
var tag: String = ""

func snap(n: String) -> void:
	if shots:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("/tmp/fit/%s_%s.jpg" % [tag, n], 0.9)

func _rect(c: Node) -> Rect2:
	if c is TouchScreenButton:
		return Rect2(c.global_position, c.texture_normal.get_size() * c.global_scale)
	return (c as Control).get_global_rect()

func run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	shots = args.has("shots")
	DirAccess.make_dir_recursive_absolute("/tmp/fit")
	for ph in PHONES:
		if args.size() > 2 and ph[0] != args[2]:
			continue
		await _phone(ph)

func _phone(ph: Array) -> void:
	tag = ph[0]
	SaveGame.has_progress = true
	GameData.reset_run()
	GameData.selected = 0
	var css: Vector2i = ph[1]
	get_window().size = css * (2 if shots else 1)
	SafeArea.simulate(float(ph[2]) / css.x, 0.0, float(ph[2]) / css.x, float(ph[3]) / css.y)
	await frames(4)
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var safe := Rect2(SafeArea.left, SafeArea.top, vp.x - SafeArea.left - SafeArea.right, vp.y - SafeArea.top - SafeArea.bottom)
	await go("res://scenes/title.tscn", 0.5)
	check(safe.encloses(_rect(scene()._set_btn)), "%s 標題的設定鈕在安全範圍內" % tag)
	await snap("1title")
	await go("res://scenes/select.tscn", 0.6)
	await snap("2select")
	Engine.set_meta("story_mode", "intro")
	await go("res://scenes/story.tscn", 0.4)
	await snap("3story")
	GameData.stage_index = 0
	await go("res://scenes/stage.tscn", 0.8)
	var st: Node = scene()
	st.boss_bar.visible = true
	await frames(20)
	var bad: Array = []
	for n in st._left_hud + st._right_hud + st._center_hud:
		if n != st.go_label and n != st.continue_label and n != st.banner and not safe.grow(1.0).encloses(_rect(n)):
			bad.append("%s %s" % [n, _rect(n)])
	for a in MobileHUD.ACTIONS:
		var r: Rect2 = _rect(st.mobile_hud._button_for(a))
		if not safe.grow(1.0).encloses(r):
			bad.append("%s %s" % [a, r])
	check(bad.is_empty(), "%s 關卡資訊與按鈕都在安全範圍內 %s" % [tag, str(bad)])
	var over: Array = []
	var fixed: Array = [st._left_hud[0], st.boss_bar, st._right_hud[3], st._right_hud[0]]
	for i in fixed.size() - 1:
		if _rect(fixed[i]).intersects(_rect(fixed[i + 1])):
			over.append(i)
	check(over.is_empty(), "%s 上排資訊沒有互相重疊 %s" % [tag, str(over)])
	var cam: MultiplayerCamera = st.camera
	var half: Vector2 = vp * 0.5 / cam.zoom
	check(cam.global_position.y - half.y > -1.0 and cam.global_position.y + half.y < 1081.0, "%s 戰場上下鋪滿" % tag)
	await snap("4stage")
	st.open_pause()
	await frames(6)
	await snap("5pause")
	get_tree().paused = false
	await go("res://scenes/ending.tscn", 0.5)
	await snap("6ending")
