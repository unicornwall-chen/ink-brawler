extends TestBase
## 手機操作、敵人出手圖、攻擊距離、法寶、菁英變色、頭目血條、第二階段、配樂。

func run() -> void:
	SaveGame.has_progress = false
	GameData.reset_run()
	GameData.selected = 0
	await go("res://scenes/stage.tscn", 0.6)
	var st: Node = scene()
	var p: Player25D = st.player
	var mh: MobileHUD = st.mobile_hud
	check(AudioManager.current_bgm == "bgm_ch1" and AudioManager.current_amb == "amb_rain", "第一關配樂與雨聲")
	# 真的用觸控事件推搖桿
	var spd: Dictionary = {}
	for d in [Vector2(1, 0), Vector2(1, -1)]:
		p.global_position = Vector2(300, 950)
		var dn := InputEventScreenTouch.new(); dn.index = 2; dn.pressed = true; dn.position = Vector2(300, 700); Input.parse_input_event(dn)
		await frames(3)
		var dr := InputEventScreenDrag.new(); dr.index = 2; dr.position = Vector2(300, 700) + d.normalized() * 150.0; Input.parse_input_event(dr)
		await frames(24)      # 第 1 關下雨地滑，等速度穩定再量
		var a: Vector2 = p.global_position
		await frames(12)
		spd[d] = a.distance_to(p.global_position) / 0.2
		var up := InputEventScreenTouch.new(); up.index = 2; up.pressed = false; up.position = dr.position; Input.parse_input_event(up)
		await frames(6)
	var r: float = spd[Vector2(1, -1)] / spd[Vector2(1, 0)]
	check(spd[Vector2(1, 0)] > 100.0 and r > 0.8 and r < 1.0, "觸控斜走不會比直走快 %s" % str(spd))
	mh.move_changed.emit(Vector2(1, 0), false)
	await frames(4)
	mh.button_pressed.emit(&"attack")
	await frames(3)
	mh.move_changed.emit(Vector2(1, 0), false)
	var x0: float = p.global_position.x
	await frames(12)
	check(p.state_machine.current_name() == "AttackCombo" and absf(p.global_position.x - x0) < 40.0, "出招只有招式本身的小踏步，不會滑行 (%.1f)" % (p.global_position.x - x0))
	await frames(24)
	x0 = p.global_position.x
	await frames(30)
	check(p.global_position.x - x0 > 100.0, "搖桿按住、出招後自動接著走 (%.0f)" % (p.global_position.x - x0))
	mh.move_changed.emit(Vector2(1, 0), true)
	await frames(6)
	check(p.state_machine.current_name() == "Run", "快推兩次奔跑")
	mh.button_pressed.emit(&"attack")
	await frames(60)
	check(p.state_machine.current_name() == "Run", "衝刺攻擊後接著跑")
	mh.move_changed.emit(Vector2.ZERO, false)
	# 敵人出手圖與預警
	p.global_position = Vector2(1100, 900)
	var tex: Dictionary = {}
	var warned: int = 0
	var hits: Array = [0]
	p.damaged.connect(func(_a: float, _s: SkillData, _b: Actor25D) -> void: hits[0] += 1)
	for i in 1200:
		await get_tree().physics_frame
		p.hp = p.max_hp
		for e in enemies():
			var body: SpriteAnimator = e.get_node("VisualPivot/Body")
			if e.is_striking() and e.state_machine.current_name() in ["Idle", "Move"] and body.texture:
				var k: String = body.texture.resource_path.get_file().get_basename().get_slice("_", 1)
				tex[k] = tex.get(k, 0) + 1
			elif e.is_winding_up() and body.modulate.g < 0.95:
				warned += 1
	check(tex.get("atk3", 0) > 50 and tex.get("atk3", 0) > 5 * (tex.get("idle", 0) + tex.get("walk1", 0)), "敵人出手顯示攻擊圖 %s" % str(tex))
	check(warned > 50, "出手前有泛紅預警")
	check(hits[0] >= 5, "站著不動會被打中 (%d 次)" % hits[0])
	# 攻擊距離
	for e in enemies():
		e.free()
	st.zones[0].active = false
	p.global_position = Vector2(700, 900)
	var far: int = 0
	for d in range(80, 300, 10):
		var e: Enemy25D = load("res://scenes/enemy.tscn").instantiate()
		st.add_child(e)
		await frames(2)
		e.set_physics_process(false)
		e.global_position = p.global_position + Vector2(d, 0)
		p.state_machine.transition_to("Idle")
		p.set_facing(1)
		p.ground_velocity = Vector2.ZERO
		await frames(3)
		var h: float = e.hp
		p.state_machine.input_action(&"attack")
		await frames(34)
		if e.hp < h:
			far = d
		e.free()
	check(far >= 150 and far <= 240, "普攻距離與刀光一致 (%d px)" % far)
	# 菁英變色 + 掉法寶 + 使用
	var z: EncounterZone = st.zones[st.mid_zone_idx]
	for zz in st.zones:
		zz.cleared = zz != z
	st.zone_index = st.mid_zone_idx
	p.global_position = Vector2(z.lock_left + 1000, 900)
	st.camera.global_position.x = z.lock_left + 960
	if not z.active:
		z.start()
	await wait(1.0)
	var elite: Enemy25D = null
	for e in enemies():
		if e.super_armor:
			elite = e
	check(elite != null and (elite.get_node("VisualPivot/Body") as SpriteAnimator).modulate.b < 0.8, "中段菁英有變色")
	for e in enemies():
		if e != elite:
			e.set_physics_process(false)
	elite.set_physics_process(false)
	elite.global_position = p.global_position + Vector2(100, 0)
	elite.hp = 1.0
	p.set_facing(1)
	p.state_machine.transition_to("Idle")
	p.state_machine.input_action(&"attack")
	await wait(1.6)
	var item: PickupItem = null
	for c in st.get_children():
		if c is PickupItem:
			item = c
	check(item != null or p.treasures.size() > 0, "菁英倒下掉落法寶")
	if item:
		p.global_position = item.global_position
		await wait(0.4)
	check(p.treasures.size() == 1 and st.item_label.text != "", "撿到法寶，道具鍵顯示數量 [%s]" % st.item_label.text)
	mh.button_pressed.emit(&"item")
	await frames(3)
	check(p.treasures.is_empty(), "按道具鍵使用法寶")
	# 疾風符連用不會永久加速
	var haste: ItemData = load("res://src/resources/items/treasure_haste.tres")
	p.speed_mult = 1.0
	haste.apply_active(p)
	haste.apply_active(p)
	await wait(haste.duration + 0.3)
	check(is_equal_approx(p.speed_mult, 1.0), "加速符連用後恢復原速")
	# 最終頭目：名稱、配樂、第二階段
	GameData.stage_index = 9
	await go("res://scenes/stage.tscn", 0.6)
	st = scene()
	p = st.player
	z = st.zones[-1]
	st.zone_index = st.zones.size() - 1
	for zz in st.zones:
		zz.cleared = zz != z
	z.waves.clear()
	p.global_position = Vector2(z.lock_left + 900, 900)
	st.camera.global_position.x = z.lock_left + 960
	z.start()
	await wait(1.0)
	check(st.boss_bar.visible and st.boss_bar.boss_name == "墨煞", "頭目血條顯示名字")
	check(AudioManager.current_bgm == "bgm_final", "最終頭目配樂")
	var boss: Enemy25D = st._boss_actor
	p.set_invuln(&"test", true)
	boss.hp = boss.max_hp * 0.49
	await wait(0.4)
	check((boss.get_node("VisualPivot/Body") as SpriteAnimator).sprite_prefix == "boss_mosha_p2", "墨煞進入第二階段")
	boss.hp = 1.0
	boss.global_position = p.global_position + Vector2(100, 0)
	p.set_facing(1)
	p.state_machine.input_action(&"attack")
	await wait(1.0)
	check(not boss.alive and st.cleared_all and AudioManager.current_bgm == "jingle_clear", "打倒頭目過關")
	await wait(4.0)
	check(scene_name() == "story.tscn", "過關後進結尾劇情 (%s)" % scene_name())
