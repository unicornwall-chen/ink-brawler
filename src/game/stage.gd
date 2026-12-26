extends Node2D
## 關卡：長卷軸地圖分成數個鎖屏戰鬥區（含中段菁英、可破壞墨壇補給與關底頭目戰），支援單人與最多 2 人連線共鬥。

const STAGE_W: float = 1920.0
const HERO_VIEW: float = 1.55

class InkSupplyJar extends Breakable:
	const JAR: Texture2D = preload("res://assets/items/prop_jar.png")
	const BOX: Texture2D = preload("res://assets/items/prop_box.png")
	var _t: float = 0.0
	var _is_tea: bool = true

	func setup(pos: Vector2, is_tea: bool = true) -> void:
		position = pos
		_is_tea = is_tea
		hp = 1
		collision_layer = 4
		collision_mask = 0
		var col := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(72, 72)
		col.shape = rect
		add_child(col)
		queue_redraw()

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()
		# 走到旁邊就會撿起；用招式打到也可以
		for n in get_tree().get_nodes_in_group("players"):
			var p: Player25D = n as Player25D
			if p and p.alive and not is_queued_for_deletion():
				var d: Vector2 = p.global_position - global_position
				if Vector2(d.x, d.y * 1.6).length() < PickupItem.PICK_RADIUS:
					hit_by(p)
					return

	func _draw() -> void:
		# 水墨補給酒罈／茶壺（帶淡金微光提示）
		var glow: float = 0.25 + 0.15 * sin(_t * 3.5)
		draw_circle(Vector2(0, -18), 44.0, Color(0.92, 0.78, 0.36, glow))
		var tex: Texture2D = JAR if _is_tea else BOX
		draw_circle(Vector2(0, 14), 30.0, Color(0, 0, 0, 0.20))
		draw_texture_rect(tex, Rect2(-52, -78, 104, 104), false)

	func hit_by(attacker: Actor25D) -> void:
		if attacker.team != Actor25D.Team.PLAYER:
			return
		hp -= 1
		if hp > 0 or is_queued_for_deletion():
			return
		AudioManager.sfx("pickup")
		var p := attacker as Player25D
		if p and p.alive:
			AudioManager.sfx("heal")
			if _is_tea:
				p.heal(35.0)
				p.add_qi(30.0)
			else:
				p.add_qi(100.0)
				p.add_ult(50.0)
			GameData.score += 150
			var st := get_parent()
			if st and st.has_method("_show_banner"):
				st.call("_show_banner", "拾得回春酒！氣血回復" if _is_tea else "拾得丹青符！氣力充盈")
		queue_free()


var stage: Dictionary
var player: Player25D
var ally_player: Player25D
var all_players: Array[Player25D] = []
var camera: MultiplayerCamera
var zones: Array[EncounterZone] = []
var zone_index: int = 0
var mid_zone_idx: int = -1
var hud_hp: ProgressBar
var hud_qi: ProgressBar
var hud_ult: ProgressBar
var _qi_mark: ColorRect
var _ring_skill: ChargeRing
var _ring_ult: ChargeRing
var _toast_lbl: Label
var _toast_tw: Tween
var _skill_ready: bool = false
var _ult_ready: bool = false
var _deny_t: float = -10.0
var resume: Dictionary = {}          # 讀檔回到關卡途中時的進度
var hud_label: Label
var hud_p2_hp: ProgressBar
var stage_name_lbl: Label
var go_label: Label
var boss_bar: BossHealthBar
var continue_label: Label
var banner: Label
var _banner_ink: TextureRect
var cleared_all: bool = false
var stage_len: float = 0.0
var _seen: Dictionary = {}
var pause_panel: SettingsPanel
var mobile_hud: MobileHUD
var item_label: Label
var bag_bar: BagBar
var _bag_told: bool = false
var _item_icon: Node2D
var _item_shown: ItemData
var _right_hud: Array[Control] = []      # 靠右對齊的 HUD，寬螢幕時跟著右移
var _left_hud: Array = []
var _center_hud: Array[Control] = []
var _hud_base: Dictionary = {}
var _boss_actor: Enemy25D
var _phase2_done: bool = false
var _leaving: bool = false

func _ready() -> void:
	FloorPlane.enabled = true
	Fx.stage = self
	y_sort_enabled = true        # 越靠近鏡頭的角色畫在越前面
	stage = GameData.stages[GameData.stage_index]
	GameData.stage_start_score = GameData.score
	_bind_keys()
	resume = GameData.resume
	GameData.resume = {}
	var sections: int = int(stage["waves"])
	mid_zone_idx = maxi(1, sections / 2 - 1)
	stage_len = STAGE_W * float(sections)
	_build_background()
	if GameData.stage_index in Weather.RAIN_STAGES:
		var w := Weather.new()
		add_child(w)
		w.setup(GameData.stage_index, stage_len, STAGE_W)
	var diff: DifficultyConfig = load(GameData.difficulty_path)
	AIManager.set_difficulty(diff)
	ContinueSystem.reset(diff.continue_limit)
	ContinueSystem.game_over.connect(_on_game_over)
	_spawn_players()
	_build_camera()
	for i in sections:
		_build_zone(i, i == sections - 1)
	_spawn_supply_jars(sections)
	_build_hud()
	_show_banner(String(stage["name"]))
	AudioManager.play_stage_bgm(GameData.stage_index)
	AudioManager.play_stage_ambience(GameData.stage_index)
	var warm: Array = ["hit", "hit_heavy", "hit_armor", "player_hurt", "player_down", "enemy_warn", "enemy_swing", "arrow", "quake", "cast", "blink", "umbrella", "growl", "hoof", "palm", "thunder", "ice", "brush", "wind", "ink_die", "boss_die", "skill", "ult_charge", "ult_boom", "jump", "land", "step", "grab", "throw", "pickup", "heal", "jar_break", "wave", "go", "gong", "tick", "continue"]
	warm.append_array(["ready", "ready_skill", "deny", "splash", "zap", "savegame"])
	for p in all_players:
		warm.append("swing_" + p.hero_id)
		for v in ["_atk", "_fin", "_skill", "_ult", "_hurt", "_down"]:
			warm.append(p.hero_id + v)
	for k in STAGE_FOES[clampi(GameData.stage_index, 0, 9)]:
		for v in ["_atk", "_hurt", "_down"]:
			warm.append(k + v)
	AudioManager.warm(warm)
	Fx.warm()
	_apply_resume()
	if not NetworkManager.is_online() and resume.is_empty():
		SaveGame.store_progress()

func _exit_tree() -> void:
	FloorPlane.enabled = false
	if Fx.stage == self:
		Fx.stage = null

func _bind_keys() -> void:
	var m: Dictionary = {"move_left": KEY_LEFT, "move_right": KEY_RIGHT, "move_up": KEY_UP, "move_down": KEY_DOWN,
		"attack": KEY_J, "jump": KEY_K, "skill": KEY_L, "item": KEY_U, "ultimate": KEY_I, "dash": KEY_SPACE, "item_next": KEY_O, "continue": KEY_ENTER}
	for a in m:
		if not InputMap.has_action(a):
			InputMap.add_action(a)
		if InputMap.action_get_events(a).is_empty():
			var ev: InputEventKey = InputEventKey.new()
			ev.physical_keycode = m[a]
			InputMap.action_add_event(a, ev)
	var alt: Dictionary = {"move_left": KEY_A, "move_right": KEY_D, "move_up": KEY_W, "move_down": KEY_S}
	for a in alt:
		var ev2: InputEventKey = InputEventKey.new()
		ev2.physical_keycode = alt[a]
		if not InputMap.action_has_event(a, ev2):
			InputMap.action_add_event(a, ev2)

func _build_background() -> void:
	var tex: Texture2D = load("res://assets/bg/stage_%02d.jpg" % (GameData.stage_index + 1))
	var tex_w: float = float(tex.get_width())
	var tex_h: float = float(tex.get_height())
	var scale_y: float = 1080.0 / tex_h
	var tile_w: float = tex_w * scale_y
	var count: int = int(ceil(stage_len / tile_w)) + 1
	# 左右各多鋪一張，寬螢幕手機才不會露出空白
	for k in range(-1, count + 1):
		var bg: Sprite2D = Sprite2D.new()
		bg.texture = tex
		bg.centered = false
		bg.z_index = -100
		bg.position = Vector2(float(k) * tile_w, 0.0)
		bg.scale = Vector2(scale_y, scale_y)
		bg.flip_h = (absi(k) % 2 == 1)
		add_child(bg)

func _char_dict_by_id(cid: String) -> Dictionary:
	for c in GameData.characters:
		if String(c["id"]) == cid:
			return c
	return GameData.current_character()

func _spawn_one_player(c: Dictionary, pos: Vector2, peer_id: int, is_local: bool) -> Player25D:
	var p: Player25D = load("res://scenes/player.tscn").instantiate()
	p.name = "Player_%d" % peer_id
	p.max_hp = float(c["hp"])
	p.walk_speed = float(c["walk"])
	p.run_speed = float(c["run"])
	p.damage_scale = float(c["dmg"])
	p.hero_id = String(c["id"])
	p.position = pos
	p.use_keyboard = is_local
	if NetworkManager.is_online():
		p.set_multiplayer_authority(peer_id)
		var sync := PlayerNetSync.new()
		sync.name = "PlayerNetSync"
		p.add_child(sync)
	add_child(p)
	var body: SpriteAnimator = p.get_node("VisualPivot/Body")
	body.set_prefix(String(c["id"]))
	p.view_scale = HERO_VIEW
	p.setup_hero(String(c["id"]))
	var ult: UltimateState = p.get_node("StateMachine/Ultimate") as UltimateState
	ult.cut_in_started.connect(_on_cut_in)
	p.qi = 40.0
	p.ult = 30.0
	p.charge_denied.connect(_on_charge_denied.bind(p))
	all_players.append(p)
	return p

func _spawn_players() -> void:
	all_players.clear()
	if NetworkManager.is_online() and NetworkManager.players.size() > 0:
		var ids: Array = NetworkManager.players.keys()
		ids.sort()
		var local_id: int = multiplayer.get_unique_id()
		var count: int = mini(ids.size(), NetworkManager.MAX_PLAYERS)
		AIManager.player_count = maxi(1, count)
		for idx in count:
			var pid: int = int(ids[idx])
			var pinfo: Dictionary = NetworkManager.players[pid]
			var c: Dictionary = _char_dict_by_id(String(pinfo.get("character", "")))
			var pos := Vector2(240.0 + float(idx) * 110.0, 840.0 + float(idx) * 90.0)
			var p := _spawn_one_player(c, pos, pid, pid == local_id)
			if pid == local_id:
				player = p
			else:
				ally_player = p
		if player == null and not all_players.is_empty():
			player = all_players[0]
			player.use_keyboard = true
	else:
		AIManager.player_count = 1
		player = _spawn_one_player(GameData.current_character(), Vector2(260, 870), 1, true)

func _build_camera() -> void:
	camera = MultiplayerCamera.new()
	camera.position = Vector2(960, 540)
	camera.lock_left = 0
	camera.lock_right = int(stage_len)
	add_child(camera)

func _build_zone(i: int, last: bool) -> void:
	var z: EncounterZone = EncounterZone.new()
	var shape: CollisionShape2D = CollisionShape2D.new()
	var r: RectangleShape2D = RectangleShape2D.new()
	r.size = Vector2(240, 700)
	shape.shape = r
	z.add_child(shape)
	z.collision_mask = 2
	z.position = Vector2(STAGE_W * float(i) + 1100.0, 870)
	z.lock_left = int(STAGE_W * float(i))
	z.lock_right = int(STAGE_W * float(i + 1))
	z.set_meta("zone_idx", i)
	add_child(z)
	z.camera_path = z.get_path_to(camera)
	var enemy: PackedScene = load("res://scenes/enemy.tscn")
	var base_n: int = 2 + GameData.stage_index / 3
	if last and String(stage["boss"]) != "":
		z.is_boss_zone = true
		z.boss_scene = enemy
		z.set_meta("boss_name", String(stage["boss"]))
		z.add_wave(enemy, base_n, EncounterZone.SpawnSide.RIGHT)
	elif i == mid_zone_idx:
		# 中段菁英波：先鋒小隊 + 中段菁英墨將
		z.set_meta("is_mid_elite", true)
		z.add_wave(enemy, base_n, EncounterZone.SpawnSide.RIGHT)
		z.add_wave(enemy, maxi(2, base_n), EncounterZone.SpawnSide.LEFT)
	else:
		# 多樣化波次節奏：熱身正攻 -> 前後夾擊 -> 天降突襲 -> 破門伏擊
		match i % 4:
			0:
				z.add_wave(enemy, base_n, EncounterZone.SpawnSide.RIGHT)
				z.add_wave(enemy, base_n + 1, EncounterZone.SpawnSide.RIGHT)
			1:
				z.add_wave(enemy, base_n, EncounterZone.SpawnSide.RIGHT)
				z.add_wave(enemy, base_n, EncounterZone.SpawnSide.LEFT)
			2:
				z.add_wave(enemy, base_n + 1, EncounterZone.SpawnSide.SKY)
				z.add_wave(enemy, base_n, EncounterZone.SpawnSide.RIGHT)
			_:
				z.add_wave(enemy, base_n, EncounterZone.SpawnSide.DOOR)
				z.add_wave(enemy, base_n + 1, EncounterZone.SpawnSide.LEFT)
	z.wave_started.connect(_on_wave_started.bind(z))
	z.zone_cleared.connect(_on_zone_cleared)
	z.go_arrow_requested.connect(_on_go)
	zones.append(z)

func _spawn_supply_jars(sections: int) -> void:
	# 中段菁英後與關底頭目前放置可擊破墨壇補給（回血茶壺／氣力符），讓長關卡有喘息與操作回饋
	var jar_spots: Array[int] = [mid_zone_idx + 1, sections - 1]
	for idx in jar_spots.size():
		var sec: int = clampi(jar_spots[idx], 1, sections - 1)
		var jar := InkSupplyJar.new()
		jar.setup(Vector2(STAGE_W * float(sec) + 280.0, 790.0 + float(idx) * 150.0), idx == 0)
		add_child(jar)

func _on_go() -> void:
	if not cleared_all:
		go_label.visible = true
		AudioManager.sfx("go")
		go_label.modulate.a = 1.0

func _on_zone_cleared(z: EncounterZone) -> void:
	zone_index += 1
	_update_stage_progress()
	for n in get_tree().get_nodes_in_group("players"):      # 清完一區喘口氣
		if (n as Player25D).alive:
			(n as Player25D).heal(25.0)
	if zone_index < zones.size() and not NetworkManager.is_online():
		SaveGame.store(SaveGame.AUTO, save_snapshot())      # 每清完一區自動存檔
		_toast("已自動存檔")
	if zone_index == mid_zone_idx:
		_show_banner("中段強敵逼近！")
	if zone_index >= zones.size():
		cleared_all = true
		go_label.visible = false
		GameData.score += 1000 * (GameData.stage_index + 1)
		_show_banner("關卡完成！")
		get_tree().create_timer(0.9, false).timeout.connect(func() -> void:
			if is_instance_valid(player) and player.alive:
				AudioManager.voice(player, player.hero_id + "_win", 2.0, true))
		AudioManager.play_bgm("jingle_clear", 0.0)
		await get_tree().create_timer(4.0, false).timeout
		if _leaving:
			return
		_leaving = true
		Engine.set_meta("story_mode", "outro")
		get_tree().change_scene_to_file("res://scenes/story.tscn")

func _update_stage_progress() -> void:
	if stage_name_lbl:
		var cur: int = mini(zone_index + 1, zones.size())
		stage_name_lbl.text = "%s  (%d/%d)" % [String(stage["name"]), cur, zones.size()]

func _build_hud() -> void:
	var hud: CanvasLayer = CanvasLayer.new()
	add_child(hud)
	var paper: ColorRect = ColorRect.new()
	paper.set_script(load("res://src/shaders/InkScreenFx.gd"))
	paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pm: ShaderMaterial = ShaderMaterial.new()
	pm.shader = load("res://src/shaders/ink_paper_screen.gdshader")
	pm.set_shader_parameter("paper_tex", load("res://assets/ui/paper_tile.png"))      # 紙紋預先算好，不必每個像素即時運算
	pm.set_shader_parameter("use_paper_tex", true)
	paper.material = pm
	hud.add_child(paper)
	var c: Dictionary = GameData.current_character()
	var extra_left: Array = []
	# 左上角角色資訊墨底
	var hud_bg := Panel.new()
	hud_bg.position = Vector2(20, 14)
	hud_bg.size = Vector2(600, 172)
	var hsb := StyleBoxFlat.new()
	hsb.bg_color = Color(0.06, 0.06, 0.08, 0.62)
	hsb.border_color = Color(0.82, 0.74, 0.56, 0.75)
	hsb.set_border_width_all(2)
	hsb.set_corner_radius_all(12)
	hud_bg.add_theme_stylebox_override("panel", hsb)
	hud.add_child(hud_bg)
	var portrait: TextureRect = TextureRect.new()
	portrait.texture = load("res://assets/chars/%s_portrait.png" % c["id"])
	portrait.position = Vector2(30, 20)
	portrait.scale = Vector2(0.5, 0.5)
	hud.add_child(portrait)
	hud_label = UiKit.styled_label(String(c["name"]), 40, Color(0.98, 0.95, 0.88), Color(0.05, 0.05, 0.07, 0.95), 5, false)
	hud_label.position = Vector2(170, 20)
	hud.add_child(hud_label)
	hud_hp = _bar(Vector2(212, 72), Color(0.76, 0.16, 0.12), "血")
	hud.add_child(hud_hp)
	hud_qi = _bar(Vector2(212, 106), Color(0.22, 0.46, 0.78), "氣")
	hud.add_child(hud_qi)
	hud_ult = _bar(Vector2(212, 140), Color(0.86, 0.62, 0.16), "意")
	hud.add_child(hud_ult)
	# 氣力條上的白線：到這裡就能放絕技
	_qi_mark = ColorRect.new()
	_qi_mark.color = Color(1, 1, 1, 0.85)
	_qi_mark.size = Vector2(4, 26)
	_qi_mark.position = Vector2(378.0 * HeroKit.skill_cost(player.hero_id) / 100.0, 0)
	hud_qi.add_child(_qi_mark)
	if Weather.raining():
		var tip: Label = UiKit.styled_label("雨天　地滑・積水減速・雷擊導電", 36, Color(0.86, 0.94, 1.0), Color(0.05, 0.05, 0.07, 0.98), 10, false)
		tip.position = Vector2(30, 192)
		hud.add_child(tip)
		extra_left.append(tip)
	_toast_lbl = UiKit.styled_label("", 34, Color(0.98, 0.94, 0.82), Color(0.05, 0.05, 0.07, 0.95), 7, false)
	_toast_lbl.position = Vector2(30, 240)
	hud.add_child(_toast_lbl)
	# 雙人連線時顯示 2P 隊友血條
	if ally_player != null:
		var p2_bg := Panel.new()
		p2_bg.position = Vector2(640, 14)
		p2_bg.size = Vector2(360, 92)
		p2_bg.add_theme_stylebox_override("panel", hsb)
		hud.add_child(p2_bg)
		var p2_lbl: Label = UiKit.styled_label("2P 隊友", 30, Color(0.98, 0.95, 0.88), Color(0.05, 0.05, 0.07, 0.95), 4, false)
		p2_lbl.position = Vector2(658, 18)
		hud.add_child(p2_lbl)
		hud_p2_hp = _bar(Vector2(658, 60), Color(0.24, 0.68, 0.36))
		hud_p2_hp.size = Vector2(324, 24)
		hud.add_child(hud_p2_hp)
		extra_left.append_array([p2_bg, p2_lbl, hud_p2_hp])
	# 右上角關卡名與區域進度墨底
	var stage_bg := Panel.new()
	stage_bg.position = Vector2(1370, 16)
	stage_bg.size = Vector2(528, 72)
	stage_bg.add_theme_stylebox_override("panel", hsb)
	hud.add_child(stage_bg)
	stage_name_lbl = UiKit.styled_label("", 36, Color(0.98, 0.95, 0.88), Color(0.05, 0.05, 0.07, 0.95), 5, false)
	stage_name_lbl.position = Vector2(1382, 24)
	stage_name_lbl.size = Vector2(504, 56)
	stage_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_child(stage_name_lbl)
	_update_stage_progress()
	go_label = UiKit.styled_label("前進！GO ▶", 72, Color(0.98, 0.86, 0.42), Color(0.08, 0.04, 0.04, 0.95), 8, true)
	go_label.position = Vector2(1420, 122)
	go_label.visible = false
	hud.add_child(go_label)
	continue_label = UiKit.styled_label("", 80, Color(0.98, 0.88, 0.65), Color(0.08, 0.04, 0.04, 0.95), 8, false)
	continue_label.position = Vector2(0, 400)
	continue_label.size = Vector2(1920, 200)
	continue_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_child(continue_label)
	banner = UiKit.styled_label("", 118, Color(0.98, 0.94, 0.82), Color(0.05, 0.05, 0.07, 0.96), 10, true)
	banner.position = Vector2(0, 360)
	banner.size = Vector2(1920, 180)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_child(banner)
	_banner_ink = TextureRect.new()           # 字後面墊一筆濃墨，亮的場景才看得清楚
	_banner_ink.texture = load("res://assets/ui/banner.png")
	_banner_ink.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_banner_ink.stretch_mode = TextureRect.STRETCH_SCALE
	_banner_ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_ink.show_behind_parent = true
	_banner_ink.modulate.a = 0.82
	_banner_ink.visible = false
	banner.add_child(_banner_ink)
	boss_bar = BossHealthBar.new()
	boss_bar.position = Vector2(655, 66)      # 放上方，才不會壓住下緣的戰場
	boss_bar.size = Vector2(590, 40)
	boss_bar.visible = false
	hud.add_child(boss_bar)
	mobile_hud = load("res://scenes/ui/MobileHUD.tscn").instantiate() as MobileHUD
	add_child(mobile_hud)
	mobile_hud.move_changed.connect(_on_touch_move)
	mobile_hud.button_pressed.connect(_on_touch_button)
	item_label = UiKit.styled_label("", 54, Color(0.98, 0.90, 0.62), Color(0.05, 0.05, 0.07, 0.95), 8, false)
	item_label.position = Vector2(104, 112)
	_item_icon = Node2D.new()
	_item_icon.position = Vector2(99, 99)
	_item_icon.draw.connect(_draw_item_icon)
	mobile_hud.get_node("Buttons/ItemButton").add_child(_item_icon)
	mobile_hud.get_node("Buttons/ItemButton").add_child(item_label)
	bag_bar = BagBar.new()
	bag_bar.player = player
	mobile_hud.buttons.add_child(bag_bar)
	mobile_hud.item_held.connect(bag_bar.toggle)
	bag_bar.badge = WeaponBadge.new()
	(bag_bar.badge as WeaponBadge).player = player
	mobile_hud.get_node("Buttons/AttackButton").add_child(bag_bar.badge)
	for r in [["SkillButton", Color(0.42, 0.74, 1.0)], ["UltimateButton", Color(1.0, 0.80, 0.30)]]:
		var btn: TouchScreenButton = mobile_hud.get_node("Buttons/" + r[0])
		var ring := ChargeRing.new()
		ring.color = r[1]
		ring.position = btn.texture_normal.get_size() * 0.5
		ring.radius = btn.texture_normal.get_size().x * 0.5 - 4.0
		ring.text_scale = 1.35
		btn.add_child(ring)
		if r[0] == "SkillButton":
			_ring_skill = ring
		else:
			_ring_ult = ring
	# 暫停鈕：放在觸控層上方，手指才點得到
	var top := CanvasLayer.new()
	top.layer = 20
	add_child(top)
	var pause_btn := Button.new()
	pause_btn.position = Vector2(1284, 16)
	pause_btn.size = Vector2(72, 72)
	pause_btn.focus_mode = Control.FOCUS_NONE
	pause_btn.add_theme_stylebox_override("normal", hsb)
	pause_btn.add_theme_stylebox_override("hover", hsb)
	pause_btn.add_theme_stylebox_override("pressed", hsb)
	pause_btn.draw.connect(func() -> void:
		pause_btn.draw_rect(Rect2(22, 20, 10, 32), Color(0.98, 0.95, 0.88))
		pause_btn.draw_rect(Rect2(40, 20, 10, 32), Color(0.98, 0.95, 0.88)))
	pause_btn.pressed.connect(open_pause)
	top.add_child(pause_btn)
	_left_hud = [hud_bg, portrait, hud_label, hud_hp, hud_qi, hud_ult, _toast_lbl]
	_left_hud.append_array(extra_left)
	_right_hud = [stage_bg, stage_name_lbl, go_label, pause_btn]
	_center_hud = [continue_label, banner, boss_bar]
	for h in _left_hud + _right_hud + _center_hud:
		_hud_base[h] = h.position
	_layout_hud()
	get_viewport().size_changed.connect(_layout_hud)
	SafeArea.changed.connect(_layout_hud)

func _layout_hud() -> void:
	var extra: Vector2 = get_viewport_rect().size - Vector2(1920, 1080)
	# 有瀏海或圓角時，左右兩側的資訊往內讓開；上緣一起往下
	var in_l: float = maxf(0.0, SafeArea.left - 12.0)
	var in_r: float = maxf(0.0, SafeArea.right - 12.0)
	var in_t: float = maxf(0.0, SafeArea.top - 8.0)
	for h in _left_hud:
		h.position = (_hud_base[h] as Vector2) + Vector2(in_l, in_t)
	for h in _right_hud:
		h.position = (_hud_base[h] as Vector2) + Vector2(extra.x - in_r, in_t)
	for h in _center_hud:
		h.position = (_hud_base[h] as Vector2) + Vector2(extra.x * 0.5, in_t if h == boss_bar else extra.y * 0.5)

# ---------------- 暫停 ----------------
func open_pause() -> void:
	if pause_panel or _leaving or cleared_all:
		return
	mobile_hud.reset_touch()
	AudioManager.sfx("ui_ok")
	pause_panel = SettingsPanel.new(true)
	# 連線時不能讓單方停住，只開面板
	get_tree().paused = not NetworkManager.is_online()
	pause_panel.closed.connect(func() -> void:
		pause_panel = null
		get_tree().paused = false)
	pause_panel.restart_requested.connect(func() -> void:
		GameData.score = GameData.stage_start_score
		_leave_to("res://scenes/stage.tscn"))
	pause_panel.save_requested.connect(_open_save_panel)
	pause_panel.quit_requested.connect(func() -> void:
		NetworkManager.leave()
		_leave_to("res://scenes/title.tscn"))
	add_child(pause_panel)

func _leave_to(path: String) -> void:
	if _leaving:
		return
	_leaving = true
	SaveGame.save_file()
	get_tree().paused = false
	get_tree().change_scene_to_file(path)

func _notification(what: int) -> void:
	if not is_inside_tree() or mobile_hud == null:
		return
	# 手機返回鍵、切到背景、視窗失焦：自動暫停
	if what == NOTIFICATION_WM_GO_BACK_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		open_pause()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		open_pause()

# ---------------- 充能提示 ----------------
func _update_charge() -> void:
	var cost: float = HeroKit.skill_cost(player.hero_id)
	_ring_skill.set_value(player.qi / cost)
	_ring_ult.set_value(player.ult / 100.0)
	var s: bool = player.qi >= cost
	var u: bool = player.ult >= 100.0
	if s and not _skill_ready:
		AudioManager.sfx("ready_skill", -6.0)
	if u and not _ult_ready:
		AudioManager.sfx("ready")
		Fx.label(self, player.global_position, 330.0, "奧義可放！", Color(1.0, 0.86, 0.36), 60)
	_skill_ready = s
	_ult_ready = u
	hud_qi.modulate = Color(1.25, 1.25, 1.25) if s else Color(0.75, 0.75, 0.8)
	hud_ult.modulate = Color.WHITE * (1.15 + 0.25 * sin(Time.get_ticks_msec() * 0.009)) if u else Color(0.8, 0.8, 0.8)
	hud_ult.modulate.a = 1.0

## 按了但還不能放：告訴玩家差多少，不要毫無反應。
func _on_charge_denied(action: StringName, p: Player25D) -> void:
	if p != player or Time.get_ticks_msec() * 0.001 - _deny_t < 0.6:
		return
	_deny_t = Time.get_ticks_msec() * 0.001
	AudioManager.sfx("deny")
	if action == &"ultimate":
		_ring_ult.deny()
		Fx.label(self, p.global_position, 300.0, "奧義還差 %d%%" % int(ceil(100.0 - p.ult)), Color(1.0, 0.72, 0.55), 44)
	else:
		_ring_skill.deny()
		Fx.label(self, p.global_position, 300.0, "氣力不足", Color(0.70, 0.86, 1.0), 44)

# ---------------- 存檔 ----------------
func save_snapshot() -> Dictionary:
	var t: Array = []
	for i in player.treasures:
		t.append((i as ItemData).resource_path.get_file().get_basename())
	return {"zone": mini(zone_index, zones.size() - 1), "hp": player.hp / player.max_hp if player.alive else 0.5, "ult": player.ult, "treasures": t}

## 讀檔回到關卡途中：前面的戰區視為已清完，人站在目前戰區入口。
func _apply_resume() -> void:
	if resume.is_empty():
		return
	zone_index = clampi(int(resume["zone"]), 0, zones.size() - 1)
	for i in zone_index:
		zones[i].cleared = true
	var x: float = STAGE_W * float(zone_index)
	player.global_position = Vector2(x + 200.0, 870.0)
	camera.global_position.x = x + 960.0
	player.hp = maxf(1.0, player.max_hp * float(resume["hp"]))
	player.ult = float(resume["ult"])
	for t in resume["treasures"]:
		player.treasures.append(load("res://src/resources/items/%s.tres" % t))
	for c in get_children():
		if c is InkSupplyJar and (c as Node2D).position.x < x:
			c.queue_free()
	_update_stage_progress()

func _open_save_panel() -> void:
	var sp := SavePanel.new(true, save_snapshot)
	sp.load_requested.connect(func(slot: String) -> void:
		var next: String = SaveGame.restore(slot)
		if next != "":
			_leave_to(next))
	add_child(sp)

func _toast(t: String) -> void:
	_toast_lbl.text = t
	_toast_lbl.modulate.a = 1.0
	if _toast_tw and _toast_tw.is_valid():
		_toast_tw.kill()
	_toast_tw = create_tween()
	_toast_tw.tween_interval(1.4)
	_toast_tw.tween_property(_toast_lbl, "modulate:a", 0.0, 0.6)

# ---------------- 奧義立繪 ----------------
var _cut_in: TextureRect
var _cut_lbl: Label

func _on_cut_in(title: String, who: Actor25D) -> void:
	var p: Player25D = who as Player25D
	if _cut_in == null:
		var lay := CanvasLayer.new()
		lay.layer = 5
		add_child(lay)
		_cut_in = TextureRect.new()
		_cut_in.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_cut_in.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_cut_in.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cut_in.size = Vector2(900, 1200)
		lay.add_child(_cut_in)
		_cut_lbl = UiKit.styled_label("", 132, Color(0.98, 0.94, 0.82), Color(0.05, 0.05, 0.07, 0.96), 12, true)
		lay.add_child(_cut_lbl)
	_cut_in.texture = load("res://assets/chars/%s_full.png" % p.hero_id)
	_cut_lbl.text = title
	var y: float = get_viewport_rect().size.y - 1080.0
	_cut_in.position = Vector2(-900, 10.0 + y)
	_cut_in.modulate.a = 1.0
	_cut_lbl.position = Vector2(700, 250)
	_cut_lbl.modulate.a = 0.0
	var tw: Tween = create_tween()
	tw.tween_property(_cut_in, "position:x", 20.0, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_cut_lbl, "modulate:a", 1.0, 0.14)
	tw.tween_property(_cut_in, "position:x", 60.0, 0.40)
	tw.tween_property(_cut_in, "position:x", -900.0, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_cut_lbl, "modulate:a", 0.0, 0.22)

# ---------------- 波次與配樂 ----------------
func _on_wave_started(_index: int, z: EncounterZone) -> void:
	if z.current_side == EncounterZone.SpawnSide.BOSS:
		AudioManager.play_boss_bgm(GameData.stage_index)
		AudioManager.sfx("gong")
		_show_banner(String(stage["boss"]))
	else:
		AudioManager.sfx("wave")

func _bar(pos: Vector2, col: Color, tag: String = "") -> ProgressBar:
	var p: ProgressBar = ProgressBar.new()
	p.position = pos
	p.size = Vector2(378, 26)
	p.custom_minimum_size = Vector2(0, 0)
	p.show_percentage = false
	p.max_value = 100
	var fg: StyleBoxFlat = StyleBoxFlat.new()
	fg.bg_color = col
	var bg: StyleBoxFlat = StyleBoxFlat.new()
	bg.bg_color = Color(0.1, 0.1, 0.1, 0.6)
	p.add_theme_stylebox_override("fill", fg)
	p.add_theme_stylebox_override("background", bg)
	p.add_theme_font_size_override("font_size", 4)      # 不設小字級，條會被預設字撐高
	if tag != "":
		var l: Label = UiKit.styled_label(tag, 28, Color(0.98, 0.95, 0.88), Color(0.05, 0.05, 0.07, 0.95), 5, false)
		l.position = Vector2(-38, -8)
		p.add_child(l)
	return p

func _on_touch_move(dir: Vector2, running: bool) -> void:
	if player:
		player.set_move_vector(dir, running)

func _on_touch_button(action: StringName) -> void:
	if player:
		if action == &"continue":
			return
		if player.alive:
			player.press_action(action)
		else:
			ContinueSystem.request_continue(player)

var _banner_tw: Tween

func _show_banner(t: String, font_size: int = 118) -> void:
	banner.text = t
	banner.add_theme_font_size_override("font_size", font_size)
	banner.modulate.a = 1.0
	_banner_ink.visible = t != ""
	var tw_px: float = banner.get_theme_font("font").get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_banner_ink.size = Vector2(tw_px + 300.0, float(font_size) * 1.75)
	_banner_ink.position = Vector2((1920.0 - _banner_ink.size.x) * 0.5, float(font_size) * 0.58 - _banner_ink.size.y * 0.5 + 8.0)
	# 前一句還在淡出就先停掉，不然新字會被一起淡掉
	if _banner_tw and _banner_tw.is_valid():
		_banner_tw.kill()
	var tw: Tween = create_tween()
	_banner_tw = tw
	tw.tween_interval(1.6)
	tw.tween_property(banner, "modulate:a", 0.0, 0.8)

func _process(delta: float) -> void:
	if player == null:
		return
	hud_hp.value = 100.0 * player.hp / player.max_hp
	hud_qi.value = 100.0 * player.qi / player.max_qi
	hud_ult.value = player.ult
	GameData.play_sec += delta
	_update_charge()
	if hud_p2_hp and ally_player and is_instance_valid(ally_player):
		hud_p2_hp.value = 100.0 * ally_player.hp / ally_player.max_hp
	if go_label.visible:
		go_label.position.x = get_viewport_rect().size.x - 470.0 - SafeArea.right + sin(Time.get_ticks_msec() / 150.0) * 20.0
		if player.global_position.x > STAGE_W * float(zone_index) + 200.0:
			go_label.visible = false
	if not player.alive:
		var t: float = ContinueSystem.time_left(player)
		if t > 0.0:
			continue_label.text = "接關？ %d\n按任一按鈕（剩 %d 次）" % [int(ceil(t)), ContinueSystem.continues_left]
			if Input.is_action_just_pressed("continue") or Input.is_action_just_pressed("attack"):
				ContinueSystem.request_continue(player)
		else:
			continue_label.text = "" if not ContinueSystem.all_players_down() else "遊戲結束"
	else:
		continue_label.text = ""
	_update_boss_bar()
	_update_item_label()
	_configure_new_enemies()
	_check_phase2()

## 每一關出場的敵人種類（依企劃書：每關加入一種新敵人）
const STAGE_FOES: Array = [
	["mozu", "mozu", "mogong"],
	["mozu", "moquan", "mogong"],
	["mozu", "mogong", "mofa", "moquan"],
	["moqi", "mogong", "mozu"],
	["modun", "mogong", "moqi", "mozu"],
	["modun", "mofa", "moquan", "moqi"],
	["moyuan", "mogong", "moquan", "mozu"],
	["moseng", "mofa", "modun", "moyuan"],
	["moqi", "modun", "mofa", "moseng", "moquan"],
	["moseng", "moyuan", "mofa", "modun", "moqi"],
]
const STAGE_BOSSES: Array[String] = [
	"boss_mozutoumu", "boss_moquanwang", "boss_molouzhu", "boss_moqijiang", "boss_moduntongling",
	"boss_moshajiangjun", "boss_moyuanwang", "boss_moranfangzhang", "boss_moshaxianfeng", "boss_mosha_p1"
]
## 頭目原圖大小不一，這裡統一成接近的體型
const BOSS_VIEW: Dictionary = {
	"boss_mozutoumu": 2.0, "boss_moquanwang": 2.05, "boss_molouzhu": 2.25, "boss_moqijiang": 1.95, "boss_moduntongling": 1.75,
	"boss_moshajiangjun": 2.5, "boss_moyuanwang": 2.1, "boss_moranfangzhang": 1.75, "boss_moshaxianfeng": 2.2, "boss_mosha_p1": 2.45, "boss_mosha_p2": 2.8
}
var _spawn_i: int = 0

func _apply_kind(e: Enemy25D, kind: String, view: float) -> void:
	e.setup_kind(kind)
	(e.get_node("VisualPivot/Body") as SpriteAnimator).set_prefix(kind)
	e.view_scale = view
	e.body_radius = 26.0 * view / 1.55

func _configure_new_enemies() -> void:
	for n in get_tree().get_nodes_in_group("enemies"):
		var e: Enemy25D = n as Enemy25D
		if e == null or _seen.has(e.get_instance_id()):
			continue
		_seen[e.get_instance_id()] = true
		var si: int = clampi(GameData.stage_index, 0, STAGE_FOES.size() - 1)
		var cur_zone: EncounterZone = zones[mini(zone_index, zones.size() - 1)]
		var is_mid_elite: bool = (not e.is_boss) and cur_zone.get_meta("is_mid_elite", false) and (not cur_zone.get_meta("elite_spawned", false))
		var base_hp: float = 40.0 + 8.0 * float(GameData.stage_index)
		if e.is_boss:
			_apply_kind(e, STAGE_BOSSES[si], BOSS_VIEW[STAGE_BOSSES[si]])
			e.max_hp = AIManager.scaled_boss_hp(420.0 + 125.0 * float(GameData.stage_index))
			e.super_armor = true
			e.score_value = 2000
			boss_bar.boss = e
			boss_bar.boss_name = String(stage["boss"])
			boss_bar.visible = true
			_boss_actor = e
			boss_bar.set_shield(100.0, 100.0)
		elif is_mid_elite:
			cur_zone.set_meta("elite_spawned", true)
			_apply_kind(e, String(STAGE_FOES[si][0]), 1.85)
			(e.get_node("VisualPivot/Body") as SpriteAnimator).base_modulate = Color(1.0, 0.70, 0.62)
			e.super_armor = true
			e.cooldown_mult = 0.7
			e.score_value = 600
			e.max_hp = base_hp * 2.4 * float(e.kit.get("hp", 1.0)) * AIManager.difficulty.enemy_hp_multiplier
			e.died.connect(_drop_treasure)
		else:
			var k: String = String(e.get_meta("kind", ""))
			if k == "":
				var kinds: Array = STAGE_FOES[si]
				k = String(kinds[_spawn_i % kinds.size()])
				_spawn_i += 1
			_apply_kind(e, k, 1.55)
			e.max_hp = base_hp * float(e.kit.get("hp", 1.0)) * AIManager.difficulty.enemy_hp_multiplier
		e.hp = e.max_hp
		e.damage_scale = AIManager.difficulty.enemy_damage_multiplier * 0.8 * (1.0 + 0.035 * float(GameData.stage_index))
		e.died.connect(func(_a: Actor25D) -> void: GameData.score += e.score_value)
		if not e.is_boss and not e.super_armor:
			e.died.connect(_maybe_drop)

## 頭目召喚幫手。
func spawn_minions(kind: String, count: int, by: Enemy25D) -> void:
	var scene: PackedScene = load("res://scenes/enemy.tscn")
	for i in count:
		var e: Enemy25D = scene.instantiate() as Enemy25D
		e.set_meta("kind", kind)
		e.arena = by.arena
		var side: float = 1.0 if i % 2 == 0 else -1.0
		var pos := Vector2(clampf(by.global_position.x + side * 190.0, by.arena.x + 80.0, by.arena.y - 80.0), FloorPlane.clamp_y(by.global_position.y + 60.0 * side, 20.0))
		add_child.call_deferred(e)
		e.position = pos
		Fx.splat(self, pos, 60.0, Color(0.08, 0.05, 0.12, 0.95), 1.2, 0.5)

## 中段菁英必掉一件法寶，給道具鍵使用。
func _drop_treasure(from: Actor25D) -> void:
	var pool: Array[String] = ["treasure_invincible", "treasure_haste", "treasure_freeze"]
	_drop_item(pool.pick_random(), from)

## 小兵有機會掉補血或兵器。太久沒掉時機率慢慢升高，才不會整關都沒有。
const DROP_BASE: float = 0.10
var _drop_chance: float = DROP_BASE
func _maybe_drop(from: Actor25D) -> void:
	if randf() > _drop_chance:
		_drop_chance += 0.04
		return
	_drop_chance = DROP_BASE
	var r: float = randf()
	_drop_item("heal_bao" if r < 0.42 else ("heal_lingzhi" if r < 0.58 else ("weapon_greatsword" if r < 0.79 else "weapon_leihuo")), from)

func _drop_item(id: String, from: Actor25D) -> void:
	var it: PickupItem = PickupItem.create(load("res://src/resources/items/%s.tres" % id))
	if id.begins_with("treasure_"):
		it.picked_up.connect(func(d: ItemData, _p: Player25D) -> void: _show_banner("取得" + d.item_name))
	add_child(it)
	it.launch(from.global_position)

func _update_item_label() -> void:
	var n: int = player.treasures.size()
	mobile_hud.usable[&"item"] = n > 0
	mobile_hud.usable[&"dash"] = player.dash_cooldown <= 0.0
	mobile_hud.highlight[&"item"] = bag_bar.visible
	mobile_hud.highlight[&"skill"] = _skill_ready
	mobile_hud.highlight[&"ultimate"] = _ult_ready
	if n >= 2 and not _bag_told:
		_bag_told = true
		_toast("長按道具鍵，可以選要用哪一件")
	item_label.text = "" if n == 0 else "×%d" % n
	var first: ItemData = player.selected_item()
	if first != _item_shown:
		_item_shown = first
		_item_icon.queue_redraw()

## 有法寶時，按鈕中間換成那件法寶的圖。
func _draw_item_icon() -> void:
	var tex: Texture2D = PickupItem.icon_of(_item_shown)
	if tex:
		_item_icon.draw_circle(Vector2.ZERO, 74.0, Color(0.13, 0.13, 0.17))
		_item_icon.draw_texture_rect(tex, Rect2(-62, -62, 124, 124), false)

## 最終頭目血量剩一半：換第二階段造型並加快出手。
func _check_phase2() -> void:
	if _phase2_done or GameData.stage_index != GameData.stages.size() - 1 or not is_instance_valid(_boss_actor):
		return
	if not _boss_actor.alive or _boss_actor.hp > _boss_actor.max_hp * 0.5:
		return
	_phase2_done = true
	_boss_actor.state_machine.transition_to("Idle")
	_boss_actor._cancel_attack()
	_apply_kind(_boss_actor, "boss_mosha_p2", BOSS_VIEW["boss_mosha_p2"])
	_boss_actor.cooldown_mult = 0.8
	Fx.burst(self, "splat1", _boss_actor.global_position, 120.0, 14, Color(0.08, 0.05, 0.12), 700.0, 0.8, 0.7)
	AudioManager.sfx("phase2")
	AudioManager.voice(_boss_actor, "boss_mosha_p2_phase", 3.0, true, 3.0)
	camera.shake(18.0)
	_show_banner("「%s」" % String(GameData.boss_phase2_line[1]), 64)

func _update_boss_bar() -> void:
	if boss_bar.visible and (boss_bar.boss == null or not is_instance_valid(boss_bar.boss) or not boss_bar.boss.alive):
		boss_bar.visible = false

func _on_game_over() -> void:
	continue_label.text = "遊戲結束"
	AudioManager.play_bgm("jingle_gameover", 0.0)
	AudioManager.play_ambience("")
	await get_tree().create_timer(5.0, false).timeout
	if _leaving:
		return
	_leaving = true
	get_tree().change_scene_to_file("res://scenes/title.tscn")
