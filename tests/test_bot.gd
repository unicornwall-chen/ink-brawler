extends TestBase
## 機器人打一關：-- bot 關卡(0起) 角色id [combo|smart] [easy|normal|master|shura]
func run() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var dodge: bool = a.size() > 3 and a[3] == "dodge"      # 會躲地面預警與投射物，像一般玩家
	var smart: bool = dodge or (a.size() > 3 and a[3] == "smart")
	SaveGame.has_progress = false
	GameData.reset_run()
	GameData.stage_index = int(a[1])
	for i in GameData.characters.size():
		if GameData.characters[i]["id"] == a[2]:
			GameData.selected = i
	GameData.difficulty_path = "res://src/resources/difficulties/%s.tres" % (a[4] if a.size() > 4 else "normal")
	await go("res://scenes/stage.tscn", 0.3)
	var st: Node = scene()
	var p: Player25D = st.player
	var hurt: Dictionary = {}
	p.damaged.connect(func(amt: float, _s: SkillData, by: Actor25D) -> void:
		var e: Enemy25D = by as Enemy25D
		var k: String = (e.kind + ":" + String(e._atk.get("name", "投射/區域"))) if e else "?"
		hurt[k] = float(hurt.get(k, 0.0)) + amt)
	var f: int = 0
	var deaths: int = 0
	var boss_t: int = -1
	var last_zone: int = 0
	var zone_t: Array = []
	var over: Array = [false]
	ContinueSystem.game_over.connect(func() -> void: over[0] = true)
	while f < 60 * 420 and not over[0] and not st.cleared_all:
		await get_tree().physics_frame
		f += 1
		if st.zone_index != last_zone:
			last_zone = st.zone_index
			zone_t.append(roundi(f / 60.0))
		if not p.alive:
			if ContinueSystem.request_continue(p):
				deaths += 1
			continue
		var e: Enemy25D = nearest_enemy(p)
		if e == null:
			p.set_move_vector(Vector2.RIGHT)
			continue
		if e.is_boss and boss_t < 0:
			boss_t = f
		var d: Vector2 = e.global_position - p.global_position
		if dodge and p.state_machine.current_name() in ["Idle", "Move", "Run"]:
			var esc: Vector2 = _escape(p)
			if esc != Vector2.ZERO:
				p.set_move_vector(esc)
				continue
			if p.qi >= HeroKit.skill_cost(p.hero_id) and p.qi < 80.0 and absf(d.x) < 320.0 and absf(d.y) < 60.0 and f % 40 == 0:
				p.press_action(&"skill")
		if absf(d.x) > 120.0 or absf(d.y) > 16.0:
			p.set_move_vector(Vector2(signf(d.x) if absf(d.x) > 100.0 else 0.0, signf(d.y) if absf(d.y) > 12.0 else 0.0))
		else:
			p.set_move_vector(Vector2.ZERO)
			if absf(d.x) > 4.0 and p.state_machine.current_name() in ["Idle", "Move"]:
				p.set_facing(int(signf(d.x)))
			if f % 6 == 0:
				p.press_action(&"attack")
			if smart:
				if p.qi >= 100.0:
					p.press_action(&"ultimate")
				if not p.treasures.is_empty() and e.is_boss:
					p.press_action(&"item")
	if not st.cleared_all and not over[0]:
		print("卡住：玩家 ", p.global_position, " ", p.state_machine.current_name(), " 鏡頭 ", st.camera.global_position, " 戰區 ", st.zone_index, " mi ", p.move_input, " v ", p.velocity, " gv ", p.ground_velocity, " sm ", p.speed_mult, p.slow_mult, " scr ", p.scripted_motion, " wall ", p.get_slide_collision_count(), " pull ", p._pull_left, " frozen ", p.frozen_by_item, " z ", p.z_height)
		for z in st.zones:
			print("  區 ", z.lock_left, "-", z.lock_right, " active ", z.active, " cleared ", z.cleared, " wave ", z.current_wave, "/", z.waves.size(), " alive ", z._alive_in_wave.size())
		print("  鏡頭 ", st.camera.lock_left, "-", st.camera.lock_right)
		for n in enemies():
			print("  ", n.kind, " ", n.global_position, " z", n.z_height, " hp ", n.hp, " ", n.state_machine.current_name(), " ai ", n.ai_state, n._phase, " in ", n._in_arena, " arena ", n.arena, " entering ", n.entering)
	print("BOT 第%d關 %s 過關=%s 時間=%ds 接關=%d 頭目戰=%ds 進度=%s" % [int(a[1]) + 1, a[2], st.cleared_all, f / 60, deaths, (f - boss_t) / 60 if boss_t > 0 else -1, str(zone_t)])
	var ks: Array = hurt.keys()
	ks.sort_custom(func(x: String, y: String) -> bool: return hurt[x] > hurt[y])
	var line: String = "HURT 第%d關 " % (int(a[1]) + 1)
	for k in ks.slice(0, 7):
		line += "%s=%d  " % [k, hurt[k]]
	print(line)
	check(st.cleared_all or over[0], "沒有卡關（過關或正常遊戲結束）")

func _escape(p: Player25D) -> Vector2:
	for n in get_tree().get_nodes_in_group("zones"):
		var z: ZoneAttack = n as ZoneAttack
		if z == null or z.team == Actor25D.Team.PLAYER or (z._fired and not z.mark_only):
			continue
		if z.delay - z._t > 0.75:      # 反應時間：預警出現一陣子才開始躲
			continue
		var d: Vector2 = p.global_position - z.global_position
		if z.skill.shape == SkillData.Shape.ELLIPSE:
			if Vector2(d.x, d.y / SkillData.GROUND_SQUASH).length() < z.skill.radius + 40.0:
				return d.normalized() if d.length() > 4.0 else Vector2.RIGHT
		elif absf(d.y) < z.skill.depth + 22.0 and absf(d.x) < z.skill.reach + z.skill.back:
			var up: bool = d.y < 0.0
			if p.global_position.y < FloorPlane.TOP + 40.0:
				up = false
			elif p.global_position.y > FloorPlane.BOTTOM - 40.0:
				up = true
			return Vector2(0, -1 if up else 1)
	for n in get_tree().get_nodes_in_group("projectiles"):
		var q: InkProjectile = n as InkProjectile
		if q == null or q.team == Actor25D.Team.PLAYER:
			continue
		var d: Vector2 = p.global_position - q.global_position
		if d.x * signf(q.velocity.x) > 0.0 and absf(d.x) < 420.0 and absf(d.y) < q.skill.depth + 34.0:
			return Vector2(0, 1 if (d.y >= 0.0 and p.global_position.y < FloorPlane.BOTTOM - 40.0) or p.global_position.y < FloorPlane.TOP + 40.0 else -1)
	return Vector2.ZERO
