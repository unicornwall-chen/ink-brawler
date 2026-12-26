extends TestBase
## 行囊選用、四樣掉落道具、衝刺鍵。
func item(n: String) -> ItemData:
	return load("res://src/resources/items/%s.tres" % n)
func run() -> void:
	seed(6); SaveGame.has_progress = false; GameData.reset_run(); GameData.stage_index = 1; GameData.selected = 0
	await go("res://scenes/stage.tscn", 0.5)
	var st = scene(); var p: Player25D = st.player; var mh = st.mobile_hud
	for z in st.zones: z.waves.clear()
	for e in enemies(): e.queue_free()
	p.global_position = Vector2(700, 880); await frames(5)
	# 撿起
	for n in ["heal_bao", "treasure_haste", "weapon_leihuo", "weapon_greatsword"]:
		check(item(n).apply_pickup(p), "撿起 " + n)
	check(p.treasures.size() == 4, "行囊放四件")
	check(not item("treasure_freeze").apply_pickup(p), "滿了法寶撿不起來")
	check(not item("heal_bao").apply_pickup(p), "滿血又滿袋，肉包留在地上")
	p.hp = 50.0
	check(item("heal_lingzhi").apply_pickup(p) and p.hp > 50.0 and p.treasures.size() == 4, "滿袋時補血直接吃掉")
	# 選用
	check(not st.bag_bar.visible, "行囊平常收起")
	var ib: TouchScreenButton = mh._button_for(&"item")
	ib.pressed.emit(); await wait(0.45)
	check(st.bag_bar.visible and p.treasures.size() == 4, "長按道具鍵展開行囊，不會誤用")
	if DisplayServer.get_name() != "headless":
		get_viewport().get_texture().get_image().save_jpg("/tmp/bag2.jpg", 0.92)
	ib.released.emit(); await frames(2)
	check(p.treasures.size() == 4, "長按後放開也不會用掉")
	st.bag_bar.get_node("Slot2").pressed.emit()
	check(p.selected_item().id() == "weapon_leihuo", "點第三格選到雷火符")
	await wait(0.6); check(not st.bag_bar.visible, "選好自動收起")
	ib.pressed.emit(); await frames(3); ib.released.emit(); await frames(2)
	check(p.weapon_id == "weapon_leihuo" and p.weapon_uses == 5 and p.treasures.size() == 3, "用掉選中的那件，其他還在")
	var base: float = p.damage_scale
	var e = load("res://scenes/enemy.tscn").instantiate(); st.add_child(e); e.global_position = p.global_position + Vector2(110, 0); e.max_hp = 9000.0; e.hp = 9000.0; e.set_physics_process(false)
	p.set_facing(1); await frames(4); e.max_hp = 9000.0; e.hp = 9000.0
	p.press_action(&"attack"); await wait(0.9)
	var d1: float = 9000.0 - e.hp
	check(p.weapon_uses == 4 and is_equal_approx(p.damage_scale, base), "揮一下扣一擊，傷害倍率有還原")
	p.weapon_uses = 0; e.hp = 9000.0; p.set_facing(1); e.global_position = p.global_position + Vector2(110, 0)
	p.press_action(&"attack"); await wait(0.9)
	var d0: float = 9000.0 - e.hp
	check(d0 > 0.0 and absf(d1 / d0 - 1.5) < 0.05, "雷火符傷害 1.5 倍（%.1f / %.1f）" % [d1, d0])
	p.hp = p.max_hp; p.select_item(0); p.use_treasure()
	check(p.treasures.size() == 3, "滿血不會浪費肉包")
	var snap: Dictionary = st.save_snapshot()
	check(SaveGame._clean({"hero": "qinglan", "treasures": snap["treasures"]})["treasures"].size() == 3, "行囊會存檔")
	e.queue_free(); await wait(0.3)
	# 大小與間距
	var rs: Dictionary = {}
	for a in MobileHUD.ACTIONS:
		var tb: TouchScreenButton = mh._button_for(a); var d: float = tb.texture_normal.get_size().x * tb.scale.x; rs[a] = [tb.position + Vector2(d, d) * 0.5, d * 0.5]
	var hit: Array = []
	for a in rs:
		for b in rs:
			if String(a) < String(b) and rs[a][0].distance_to(rs[b][0]) < rs[a][1] + rs[b][1]: hit.append([a, b])
	check(hit.is_empty() and rs[&"attack"][1] > rs[&"jump"][1] and rs[&"jump"][1] > rs[&"skill"][1], "按鈕分三級大小、互不重疊 %s" % str(hit))
	# 衝刺
	var x0: float = p.global_position.x
	p.set_facing(1); mh.button_pressed.emit(&"dash"); await frames(3)
	check(p.state_machine.current_name() == "Dash" and p.invulnerable, "按衝刺進入衝刺，途中無敵")
	mh.button_pressed.emit(&"dash"); await wait(0.4)
	var dx: float = p.global_position.x - x0
	check(dx > 220.0 and dx < 420.0, "衝出約 %.0f px" % dx)
	check(not p.try_dash(), "冷卻中不能連衝")
	await wait(0.5)
	p.set_move_vector(Vector2.LEFT); x0 = p.global_position.x
	check(p.try_dash(), "冷卻好了可以再衝"); await wait(0.2)
	check(p.global_position.x < x0 - 150.0, "往搖桿方向衝")
	p.set_move_vector(Vector2.ZERO); await wait(1.0)
	p.press_action(&"attack"); await frames(4); p.press_action(&"dash"); await frames(2)
	check(p.state_machine.current_name() == "Dash", "普攻途中可以衝刺脫身")
	await frames(5); p.press_action(&"attack"); await frames(2)
	check(p.state_machine.current_name() == "AttackCombo", "衝刺接普攻")
	# 掉落
	await wait(0.8)
	var seen: Dictionary = {}
	for i in 400:
		st._maybe_drop(p)
		for c in st.get_children():
			if c is PickupItem and not c.is_queued_for_deletion(): seen[c.data.id()] = int(seen.get(c.data.id(), 0)) + 1; c.free()
	check(seen.size() == 4, "小兵會掉四種道具 %s" % str(seen))
	# 截圖
	if DisplayServer.get_name() != "headless":
		p.treasures = [item("heal_bao"), item("treasure_haste"), item("weapon_leihuo"), item("treasure_freeze")]; p.bag_index = 2; p.equip_weapon("weapon_greatsword", 6, 1.8)
		var x: float = 900.0
		p.global_position = Vector2(400, 900); st.camera.global_position.x = 960
		for n in ["heal_bao", "heal_lingzhi", "weapon_greatsword", "weapon_leihuo"]:
			var it = PickupItem.create(item(n)); st.add_child(it); it.launch(Vector2(x, 980)); it.ground_velocity = Vector2.ZERO; x += 110
		await wait(1.0); p.set_facing(1); p.press_action(&"dash"); await frames(8)
		get_viewport().get_texture().get_image().save_jpg("/tmp/bag.jpg", 0.92)
