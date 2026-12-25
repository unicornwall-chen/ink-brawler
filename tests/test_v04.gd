extends TestBase
## v0.4：語音齊全、雨天影響、首頁置中、存檔格式、充能、走過去撿道具。

var st: Node
var p: Player25D

func stage(si: int, hero: int = 0, dry: bool = false) -> void:
	GameData.selected = hero
	GameData.stage_index = si
	await go("res://scenes/stage.tscn", 0.4)
	st = scene()
	p = st.player
	for z in st.zones:
		z.cleared = true
	if dry and Weather.current:
		Weather.current.free()

func foe(kind: String, pos: Vector2) -> Enemy25D:
	var e: Enemy25D = load("res://scenes/enemy.tscn").instantiate()
	e.set_meta("kind", kind)
	st.add_child(e)
	await frames(2)
	await get_tree().process_frame
	await get_tree().process_frame
	e.set_physics_process(false)
	e.max_hp = 9999.0
	e.hp = 9999.0
	e.global_position = pos
	return e

func run() -> void:
	var keep: String = SaveGame.to_text()      # 測完還原玩家自己的存檔
	await _voices()
	await _rain()
	await _title()
	await _saves()
	await _charge()
	await _pickup()
	SaveGame.apply_text(keep, true)
	SaveGame.save_file()

func _voices() -> void:
	var miss: Array = []
	for c in GameData.characters:
		for v in ["atk", "fin", "skill", "ult", "hurt", "down", "pick", "win"]:
			if AudioManager._variants("%s_%s" % [c["id"], v]).is_empty(): miss.append("%s_%s" % [c["id"], v])
	for k in ["mozu", "mogong", "moquan", "moqi", "modun", "mofa", "moyuan", "moseng"]:
		for v in ["atk", "hurt", "down"]:
			if AudioManager._variants("%s_%s" % [k, v]).is_empty(): miss.append("%s_%s" % [k, v])
	for k in Array(load("res://src/game/stage.gd").STAGE_BOSSES) + ["boss_mosha_p2"]:
		for v in ["hurt", "down"]:
			if AudioManager._variants("%s_%s" % [k, v]).is_empty(): miss.append("%s_%s" % [k, v])
		if k in ["boss_moquanwang", "boss_moyuanwang"]:
			if AudioManager._variants(k + "_cry").is_empty(): miss.append(k + "_cry")
		else:
			for i in EnemyKit.get_kit(k)["atk"].size():
				if AudioManager._variants("%s_say_%d" % [k, i + 1]).is_empty(): miss.append("%s_say_%d" % [k, i + 1])
	check(miss.is_empty(), "六俠、八種敵人、十位頭目的語音都齊全 %s" % str(miss))
	# 所有程式裡用到的音效檔都存在
	var bad: Array = []
	var re := RegEx.new()
	re.compile("sfx\\(\"([a-z0-9_]+)\"")
	for f in _scripts("res://src"):
		for m in re.search_all(FileAccess.get_file_as_string(f)):
			var id: String = m.get_string(1)
			if not id.ends_with("_") and AudioManager._variants(id).is_empty(): bad.append(id)
	check(bad.is_empty(), "程式用到的音效檔都存在 %s" % str(bad))
	await stage(1)
	AudioManager._voice_until.clear()
	p.press_action(&"attack")
	await frames(2)
	check(AudioManager._voice_until.has(p.get_instance_id()), "俠客出招會出聲")
	var e: Enemy25D = await foe("mozu", p.global_position + Vector2(90, 0))
	var heard: bool = false
	for i in 12:
		CombatResolver.resolve_hit(p, e, p.state_machine.combo_chain[0], 1)
		heard = heard or AudioManager._voice_until.has(e.get_instance_id())
	check(heard, "敵人被打會出聲")

func _scripts(dir: String) -> Array:
	var out: Array = []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"): out.append(dir + "/" + f)
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_scripts(dir + "/" + d))
	return out

func _coast() -> float:
	p.global_position = Vector2(300, 870)
	p.set_move_vector(Vector2.RIGHT, true)
	await frames(50)
	p.set_move_vector(Vector2.ZERO)
	var x: float = p.global_position.x
	await frames(50)
	return p.global_position.x - x

func _rain() -> void:
	check(not Weather.raining(), "晴天關卡沒有雨")
	await stage(0)
	check(Weather.raining() and Weather.current.puddles.size() == st.zones.size() * 2, "第 1 關下雨，每區兩灘積水")
	Weather.current.puddles[0]["pos"] = Vector2(3000, 870)
	var wet: float = await _coast()
	var pud: Dictionary = Weather.current.puddles[1]
	pud["pos"] = Vector2(900, 870)
	pud["rx"] = 400.0
	pud["ry"] = 140.0
	var sp: Array = []
	for start in [Vector2(700, 870), Vector2(200, 700)]:
		p.global_position = start
		p.set_move_vector(Vector2.RIGHT)
		await frames(20)
		var x: float = p.global_position.x
		await frames(12)
		sp.append(p.global_position.x - x)
		p.set_move_vector(Vector2.ZERO)
		await frames(20)
	check(sp[0] < sp[1] * 0.72, "踩進積水變慢（%.0f 對 %.0f px）" % [sp[0], sp[1]])
	# 雷擊導電：同一灘水裡的敵人一起受傷，水外的不會
	var a: Enemy25D = await foe("mozu", Vector2(800, 870))
	var b: Enemy25D = await foe("mozu", Vector2(1150, 880))
	var c: Enemy25D = await foe("mozu", Vector2(1700, 870))
	var s: SkillData = SkillData.make({"base_damage": 15.0, "radius": 105.0, "z_reach": 500.0, "guard_break": true, "kind": SkillData.Kind.SKILL, "fx": {"color": Color.WHITE}})
	ZoneAttack.spawn(p, Vector2(800, 870), s, 0.05, "thunder")
	await wait(0.4)
	check(a.hp < a.max_hp and b.hp < b.max_hp and c.hp == c.max_hp, "雷打在積水裡會導電")
	await stage(0, 0, true)
	var dry: float = await _coast()
	check(wet > dry + 50.0, "雨天地滑：停下來多滑 %.0f px（晴天 %.0f）" % [wet, dry])

func _title() -> void:
	SaveGame.slots = {"auto": SaveGame._clean({"hero": "hongxiu", "stage": 5, "zone": 3})}
	await go("res://scenes/title.tscn", 0.3)
	var off: Array = []
	var menu: int = 0
	for b in scene().find_children("*", "Button", true, false):
		if b.text in ["設定", "初入江湖", "俠客行", "宗師境", "修羅道"]: continue
		menu += 1
		if absf(b.position.x + b.size.x * 0.5 - 960.0) > 0.5: off.append(b.text)
	var xs: Array = scene()._diff_btns.map(func(b: Control) -> float: return b.position.x + b.size.x * 0.5)
	check(menu >= 3 and off.is_empty() and absf((xs[0] + xs[3]) * 0.5 - 960.0) < 0.5 and absf((xs[1] - xs[0]) - (xs[3] - xs[2])) < 0.5, "首頁按鈕與難度都對齊中線 %s" % str(xs))

func _saves() -> void:
	SaveGame.slots = {}
	GameData.reset_run()
	GameData.score = 4321
	GameData.play_sec = 700.0
	await stage(4, 3)
	st.zone_index = 2
	p.hp = p.max_hp * 0.5
	p.ult = 66.0
	p.treasures = [load("res://src/resources/items/treasure_haste.tres")]
	SaveGame.store("2", st.save_snapshot())
	var text: String = SaveGame.to_text()
	SaveGame.slots = {}
	check(SaveGame.apply_text(text, false) == "" and SaveGame.slots.has("2"), "存檔可匯出再匯入")
	SaveGame.load_file()
	GameData.reset_run()
	GameData.selected = 0
	var next: String = SaveGame.restore("2")
	check(next.ends_with("stage.tscn") and GameData.stage_index == 4 and GameData.selected == 3 and GameData.score == 4321, "讀檔回到第 5 關、紅袖、分數")
	await go(next, 0.4)
	st = scene()
	p = st.player
	check(st.zone_index == 2 and absf(p.global_position.x - (1920.0 * 2 + 200)) < 5.0 and absf(p.hp / p.max_hp - 0.5) < 0.02 and absf(p.ult - 66.0) < 1.0 and p.treasures.size() == 1, "回到第 3 戰區，氣血、墨意、法寶都還原")
	p.set_invuln(&"test", true)
	p.set_move_vector(Vector2.RIGHT)
	await wait(4.0)
	check(st.zones[2].active and not st.zones[0].active, "往前走會觸發目前戰區")
	p.set_move_vector(Vector2.ZERO)
	st.zones[2]._clear()
	check(SaveGame.slots.has("auto") and int(SaveGame.slots["auto"]["zone"]) == 4, "清完一區自動存檔")
	# 壞檔案
	var errs: Array = []
	for t in ["", "abc", "[]", "{\"format\":\"x\"}", "{\"format\":\"ink-heroes-save\",\"version\":99}", "{\"format\":\"ink-heroes-save\",\"version\":1,\"slots\":{\"1\":{\"hero\":\"nobody\"}}}"]:
		errs.append(SaveGame.apply_text(t, false) != "")
	check(not errs.has(false), "壞掉或別的檔案不會被匯入")
	SaveGame.apply_text("{\"format\":\"ink-heroes-save\",\"version\":1,\"slots\":{\"3\":{\"hero\":\"yanzi\",\"stage\":99,\"zone\":-4,\"hp\":50,\"treasures\":[\"../../x\",\"treasure_haste\"],\"difficulty\":\"zzz\",\"score\":-5}}}", false)
	var s3: Dictionary = SaveGame.slots["3"]
	check(s3["stage"] == 10 and s3["zone"] == 1 and s3["hp"] == 1.0 and s3["treasures"] == ["treasure_haste"] and s3["difficulty"] == "normal" and s3["score"] == 0, "超出範圍的數值會被修正")
	# 面板可以開、可以存
	st.open_pause()
	await wait(0.3)
	st.pause_panel.save_requested.emit()
	await wait(0.3)
	var panel: SavePanel = null
	for c in st.get_children():
		if c is SavePanel: panel = c
	check(panel != null and panel._list.get_child_count() >= 4, "暫停選單可以打開存檔面板")
	panel._try_save("1")
	check(SaveGame.slots.has("1"), "空欄位按一次就存")
	var before: String = JSON.stringify(SaveGame.slots["2"])
	GameData.score = 9999
	panel._try_save("2")
	var once: bool = JSON.stringify(SaveGame.slots["2"]) == before
	panel._try_save("2")
	check(once and int(SaveGame.slots["2"]["score"]) == 9999, "蓋掉舊存檔要按兩次")
	panel.close()
	st.pause_panel.close()

func _charge() -> void:
	await stage(1)
	p.qi = 100.0
	p.ult = 50.0
	p.press_action(&"skill")
	await wait(1.0)
	check(p.ult >= 50.0 and p.qi < 95.0, "放絕技不會扣奧義")
	var denied: Array = []
	p.charge_denied.connect(func(a: StringName) -> void: denied.append(a))
	p.press_action(&"ultimate")
	await frames(3)
	check(denied.has(&"ultimate") and p.state_machine.current_name() != "Ultimate", "奧義沒滿時按了會提示")
	p.ult = 99.0
	await wait(0.2)
	p.ult = 100.0
	await wait(0.2)
	check(st._ring_ult.value >= 1.0 and st._ult_ready, "奧義滿了按鈕發光")
	p.state_machine.transition_to("Hurt")
	p.press_action(&"ultimate")
	check(p.state_machine.current_name() == "Ultimate" and p.ult == 0.0, "充滿後連受擊中都能放")
	await wait(3.0)
	var e: Enemy25D = await foe("mozu", p.global_position + Vector2(100, 0))
	var n: int = 0
	p.ult = 0.0
	while p.ult < 100.0 and n < 100:
		CombatResolver.resolve_hit(p, e, p.state_machine.combo_chain[0], 1)
		n += 1
	check(n >= 25 and n <= 40, "約打中 %d 下充滿一次奧義" % n)

func _pickup() -> void:
	await stage(1)
	var jar: Node2D = null
	for c in st.get_children():
		if c.has_method("setup") and c is Breakable: jar = c
	st.camera.global_position.x = jar.global_position.x
	p.global_position = jar.global_position + Vector2(-400, 20)
	p.qi = 0.0
	p.ult = 0.0
	p.hp = 20.0
	p.set_move_vector(Vector2.RIGHT)
	for i in 120:
		await get_tree().physics_frame
		if not is_instance_valid(jar): break
	p.set_move_vector(Vector2.ZERO)
	check(not is_instance_valid(jar) and p.qi > 25.0, "補給走過去就撿起")
	var it: PickupItem = PickupItem.create(load("res://src/resources/items/treasure_haste.tres"))
	st.add_child(it)
	it.global_position = p.global_position + Vector2(420, 70)
	it.z_velocity = 0.0
	await wait(0.6)
	p.set_move_vector(Vector2.RIGHT)
	for i in 120:
		await get_tree().physics_frame
		if p.treasures.size() == 1: break
	p.set_move_vector(Vector2.ZERO)
	check(p.treasures.size() == 1, "法寶從旁邊走過（差 70 px）也撿得到")
