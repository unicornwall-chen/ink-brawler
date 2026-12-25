extends TestBase
## 狀態機、連擊緩衝、深度判定、局部頓幀、令牌、接關、區網房號。

func run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await frames(5)
	var p: Player25D = main.get_node("Stage/Player")
	var sm: StateMachine = p.state_machine
	check(sm.current_name() == "Idle", "初始 Idle")
	check(sm.combo_chain.size() == 4, "四段普攻資料已載入")
	check(HeroKit.skill_cost(p.hero_id) > 0.0 and HeroKit.make_skill(p) != null, "絕技資料")
	check(HeroKit.make_ultimate(p) != null, "奧義資料")

	# 連擊：連續按攻擊，靠緩衝銜接
	sm.input_action(&"attack")
	await frames(2)
	check(sm.current_name() == "AttackCombo", "普攻進入 AttackCombo")
	var combo: Node = sm.current
	var max_idx: int = 0
	for i in 90:
		if sm.current_name() == "AttackCombo":
			max_idx = maxi(max_idx, (sm.current as AttackComboState).index)
			if (sm.current as AttackComboState).index < 3 and i % 8 == 0:
				sm.input_action(&"attack")
		await get_tree().physics_frame
	check(max_idx == 3, "輸入緩衝銜接到第四段 (最高段 %d)" % (max_idx + 1))
	await frames(60)

	# 敵人與深度判定
	var es: PackedScene = load("res://scenes/enemy.tscn")
	var e1: Enemy25D = es.instantiate()
	main.get_node("Stage").add_child(e1)
	e1.global_position = p.global_position + Vector2(50, 0)
	var e2: Enemy25D = es.instantiate()
	main.get_node("Stage").add_child(e2)
	e2.global_position = p.global_position + Vector2(50, 120)
	await frames(2)
	p.set_facing(1)
	var s1: SkillData = sm.combo_chain[0]
	var hp1: float = e1.hp
	var hp2: float = e2.hp
	sm.transition_to("Idle")
	sm.input_action(&"attack")
	await frames(40)
	check(e1.hp < hp1, "同一縱深的敵人被打到 (%.1f -> %.1f)" % [hp1, e1.hp])
	check(is_equal_approx(e2.hp, hp2) or not is_instance_valid(e2), "不同縱深的敵人不被打到")

	# 局部頓幀
	var ts_before: float = Engine.time_scale
	p.apply_hitstop(100)
	check(p.is_frozen(), "受頓幀凍結")
	check(Engine.time_scale == ts_before and Engine.time_scale == 1.0, "Engine.time_scale 維持 1.0")
	await frames(10)
	check(not p.is_frozen(), "頓幀結束")

	# 跳躍高度
	sm.transition_to("Idle")
	sm.input_action(&"jump")
	await frames(3)
	check(p.z_height > 0.0 and sm.current_name() == "Jump", "跳躍離地 z=%.1f" % p.z_height)
	check(p.visual_pivot.position.y < 0.0, "VisualPivot 上移表現高度")
	await frames(60)
	check(p.is_on_ground(), "落地")

	# 令牌
	var d: DifficultyConfig = load("res://src/resources/difficulties/easy.tres")
	AIManager.set_difficulty(d)
	check(AIManager.token_limit() == 1, "簡單難度令牌 1")
	AIManager.set_difficulty(load("res://src/resources/difficulties/master.tres"))
	check(AIManager.token_limit() == 3, "宗師境令牌 3")
	var a := Node.new(); var b := Node.new(); var c := Node.new(); var dd := Node.new()
	for n in [a, b, c, dd]: add_child(n)
	var got: int = 0
	for n in [a, b, c, dd]:
		if AIManager.request_token(n): got += 1
	check(got == 3, "4 隻搶令牌只有 3 隻拿到 (%d)" % got)

	# 波次
	sm.transition_to("Idle")
	var zone: EncounterZone = main.get_node("Stage/EncounterZone")
	for i in 60:
		p.global_position.x += 8.0
		await get_tree().physics_frame
		if zone.active: break
	check(zone.active and zone.current_wave == 0, "進入戰鬥區鎖屏並開始第一波")
	var cam: MultiplayerCamera = main.get_node("Camera")
	check(cam.lock_right == 1280 and cam.lock_left == 0, "鏡頭右界鎖定")
	var peak: int = 0
	var kills: int = 0
	for i in 3000:
		if i % 12 == 0:
			sm.transition_to("Idle")
			var near: Enemy25D = null
			for n in enemies():
				var e: Enemy25D = n as Enemy25D
				if e.alive and (near == null or e.global_position.distance_to(p.global_position) < near.global_position.distance_to(p.global_position)):
					near = e
			if near:
				p.global_position = near.global_position + Vector2(-40, 0)
				p.set_facing(1)
				for k in 4:
					sm.input_action(&"attack")
					for j in 16:
						await get_tree().physics_frame
		await get_tree().physics_frame
		peak = maxi(peak, enemies().size())
		if zone.cleared: break
	check(zone.cleared, "波次全清後解鎖 (最多同時敵人 %d)" % peak)

	# 接關
	p.hp = 0
	p.alive = false
	sm.transition_to("Knockdown", {"dead": true})
	await frames(2)
	check(ContinueSystem.time_left(p) > 0.0, "倒地後開始接關倒數")
	var ok: bool = ContinueSystem.request_continue(p)
	await frames(2)
	check(ok and p.alive and p.hp == p.max_hp, "接關復活")
	check(p.invulnerable, "復活無敵")

	# 房號
	var code: String = NetworkManager.generate_room_code()
	check(code.length() == 4, "4 碼房號 " + code)
	var q: Dictionary = NetworkManager.parse_qr_payload("inkroom://%s?relay=%s" % [code, "wss://x.test".uri_encode()])
	check(q["code"] == code and q["relay"] == "wss://x.test", "QR 內容解析")
	check(NetworkManager.is_authority(), "單機即權威")
