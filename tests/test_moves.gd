extends TestBase
## 六俠每一招都打得到、而且彼此不同；八種敵人與十位頭目的每一招都放得出來。

var st: Node
var p: Player25D

func _dummy(dx: float, dy: float = 0.0, hp: float = 100000.0) -> Enemy25D:
	var e: Enemy25D = load("res://scenes/enemy.tscn").instantiate()
	e.set_meta("kind", "mozu")
	st.add_child(e)
	e.global_position = p.global_position + Vector2(dx, dy)
	await frames(2)
	await get_tree().process_frame
	await get_tree().process_frame    # 等關卡把能力套用完
	e.set_physics_process(false)      # 站著不動的木樁
	e.max_hp = hp
	e.hp = hp
	return e

func _clear() -> void:
	for n in get_tree().get_nodes_in_group("enemies"):
		n.free()
	for g in ["projectiles", "zones"]:
		for n in get_tree().get_nodes_in_group(g):
			n.free()

func _reset() -> void:
	_clear()
	p.set_invuln(&"test", true)
	p.global_position = Vector2(900, 870)
	p.state_machine.transition_to("Idle")
	p.set_facing(1)
	p.ground_velocity = Vector2.ZERO
	await frames(3)

func run() -> void:
	SaveGame.has_progress = false
	GameData.reset_run()
	var part: PackedStringArray = OS.get_cmdline_user_args()      # -- moves [heroes|foes|bosses]
	var only: String = part[1] if part.size() > 1 else ""
	if only in ["", "heroes"]:
		await _test_heroes()
	if only in ["", "foes"]:
		await _test_guard()
		await _test_foes([] if part.size() > 2 else ["mozu", "mogong", "moquan", "moqi", "modun", "mofa", "moyuan", "moseng"])
	if only in ["", "bosses"]:
		await _test_foes(Array(load("res://src/game/stage.gd").STAGE_BOSSES) + ["boss_mosha_p2"])

func _test_heroes() -> void:
	var summary: Dictionary = {}
	for h in GameData.characters.size():
		GameData.selected = h
		await go("res://scenes/stage.tscn", 0.4)
		st = scene()
		for z in st.zones:
			z.cleared = true
		p = st.player
		var id: String = p.hero_id
		var info: Dictionary = {"段數": p.state_machine.combo_chain.size()}
		# 普攻最遠距離、背後、縱深
		for probe in [["前", Vector2(1, 0), 700], ["後", Vector2(-1, 0), 400], ["縱深", Vector2(0.0, 1), 175]]:
			var far: int = 0
			await _reset()
			var hit_any: int = 0
			for d in range(40, int(probe[2]), 30):
				await _reset()
				var off: Vector2 = (probe[1] as Vector2) * float(d)
				if probe[0] == "縱深":
					off.x = 60.0
				var e: Enemy25D = await _dummy(off.x, off.y)
				var y0: float = p.global_position.y
				for k in p.state_machine.combo_chain.size():
					p.press_action(&"attack")
					var w: int = 0
					while w < 60 and p.state_machine.current_name() == "AttackCombo" and (p.state_machine.current as AttackComboState).index == k:
						if w % 6 == 0:
							p.press_action(&"attack")
						await get_tree().physics_frame
						w += 1
				for w in 50:
					await get_tree().physics_frame
				if e.hp < e.max_hp:
					hit_any += 1
					far = d
				elif far > 0:
					break
			info[probe[0]] = far
		check(info["前"] >= 100, "%s 普攻打得到 %s" % [id, str(info)])
		# 絕技
		await _reset()
		var targets: Array = []
		for o in [Vector2(150, 0), Vector2(260, 60), Vector2(330, -70)]:
			targets.append(await _dummy(o.x, o.y))
		p.qi = 100.0
		p.ult = 100.0
		p.press_action(&"skill")
		if id == "moying":      # 傘舞要被打才會反擊
			await frames(8)
			var s: SkillData = SkillData.make({"base_damage": 10.0})
			CombatResolver.resolve_hit(targets[0], p, s, -1)
		await wait(1.6)
		var n: int = targets.filter(func(e: Enemy25D) -> bool: return e.hp < e.max_hp).size()
		var dmg: float = 0.0
		for e in targets:
			dmg += e.max_hp - e.hp
		info["絕技中"] = n
		info["絕技傷害"] = roundi(dmg)
		check(n >= 1, "%s 絕技打中 %d 人，共 %d" % [id, n, dmg])
		# 奧義
		await _reset()
		targets.clear()
		for o in [Vector2(150, 0), Vector2(-260, 90), Vector2(330, -120), Vector2(-420, -60)]:
			targets.append(await _dummy(o.x, o.y))
		p.qi = 100.0
		p.ult = 100.0
		p.press_action(&"ultimate")
		await frames(3)
		check(p.state_machine.current_name() == "Ultimate", id + " 進入奧義")
		await wait(5.4)
		n = targets.filter(func(e: Enemy25D) -> bool: return e.hp < e.max_hp).size()
		dmg = 0.0
		for e in targets:
			dmg += e.max_hp - e.hp
		info["奧義傷害"] = roundi(dmg)
		check(n == 4, "%s 奧義四面都打中 (%d/4，共 %d)" % [id, n, dmg])
		check(p.state_machine.current_name() == "Idle" and p.temp_armor == false, id + " 奧義後恢復正常")
		# 空中攻擊
		await _reset()
		var e2: Enemy25D = await _dummy(110, 0)
		p.press_action(&"jump")
		await frames(14)
		p.press_action(&"attack")
		await wait(1.1)
		check(e2.hp < e2.max_hp and p.is_on_ground(), id + " 空中攻擊")
		summary[id] = info
	print("INFO ", summary)
	var sig: Dictionary = {}
	for id in summary:
		sig[str([summary[id]["段數"], summary[id]["前"], summary[id]["後"], summary[id]["縱深"]])] = true
	check(sig.size() == 6, "六俠普攻範圍各不相同")

## 盾兵：正面擋、背後有效
func _test_guard() -> void:
	GameData.selected = 0
	await go("res://scenes/stage.tscn", 0.4)
	st = scene()
	for z in st.zones:
		z.cleared = true
	p = st.player
	await _reset()
	var g: Enemy25D = await _dummy(110, 0)
	g.setup_kind("modun")
	g.set_facing(-1)
	p.press_action(&"attack")
	for i in 24:
		await get_tree().physics_frame
		if g.hp < g.max_hp and i < 30:
			print("dbg ", i, " hp ", g.hp, "/", g.max_hp, " kind ", g.kind, " f ", g.facing, " pf ", p.facing, " st ", g.state_machine.current_name(), " px ", p.global_position.x, " gx ", g.global_position.x, " guard ", g.guard_left, " ai ", g.ai_state, g._phase)
			break
	await frames(4)
	check(g.hp == g.max_hp, "盾兵正面擋下普攻")
	p.global_position.x = g.global_position.x + 110.0
	p.set_facing(-1)
	p.state_machine.transition_to("Idle")
	await frames(2)
	p.press_action(&"attack")
	await frames(24)
	check(g.hp < g.max_hp, "繞到盾兵背後有效")

## 敵人每一招
func _test_foes(kinds: Array) -> void:
	GameData.selected = 0
	await go("res://scenes/stage.tscn", 0.4)
	st = scene()
	for z in st.zones:
		z.cleared = true
	p = st.player
	for k in kinds:
		await _reset()
		p._invuln.clear()
		p.max_hp = 100000.0
		p.hp = p.max_hp
		var used: Dictionary = {}
		var hurt: Dictionary = {}
		var names: Array = EnemyKit.get_kit(k)["atk"].map(func(a: Dictionary) -> String: return a["name"])
		for a in EnemyKit.get_kit(k)["atk"]:
			_clear()
			p.global_position = Vector2(900, 870)
			p.state_machine.transition_to("Idle")
			var e: Enemy25D = load("res://scenes/enemy.tscn").instantiate()
			e.is_boss = k.begins_with("boss")
			e.set_meta("kind", k)
			e.arena = Vector2(0, 1920)
			st.add_child(e)
			await frames(2)
			st._apply_kind(e, k, 1.55)
			e.global_position = p.global_position + Vector2(clampf(float(a["max"]) * 0.7, 80.0, 420.0), 0)
			e.damage_scale = 1.0
			e._pick_target()
			var h0: float = p.hp
			e._begin_attack(a)
			var tt: float = 0.0
			while tt < 9.0 and (e.ai_state == Enemy25D.AI.ATTACK or tt < 2.6):
				await get_tree().physics_frame
				tt += 1.0 / 60.0
				if e.is_striking():
					used[a["name"]] = true
				if p.state_machine.current_name() == "Idle":
					p.global_position = Vector2(900, 870)
				if p.hp < h0:
					hurt[a["name"]] = true
			if e.ai_state == Enemy25D.AI.ATTACK and e._atk.get("name", "") == a["name"]:
				check(false, "%s 的「%s」卡住沒結束" % [k, a["name"]])
		var need: Array = names.filter(func(x: String) -> bool: return not (x in ["墨遁", "金鐘罩", "召集", "嚎叫", "喚傀"]))
		var miss: Array = need.filter(func(x: String) -> bool: return not hurt.has(x))
		check(used.size() == names.size(), "%s 每招都放得出來 %s" % [k, str(names)])
		check(miss.is_empty(), "%s 站著不動會被打中，沒中：%s" % [k, str(miss)])
