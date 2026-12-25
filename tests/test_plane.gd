extends TestBase
## 平面戰場：縱深移動範圍、上下閃箭、包圍站位、遠近大小、走路逐格。

func run() -> void:
	SaveGame.has_progress = false
	GameData.reset_run()
	GameData.selected = 0
	await go("res://scenes/stage.tscn", 0.5)
	var st: Node = scene()
	var p: Player25D = st.player
	var body: SpriteAnimator = p.get_node("VisualPivot/Body")
	for z in st.zones:
		z.cleared = true
	# 走路與跑步各 8 格都會用到
	for run_it in [false, true]:
		var seen: Dictionary = {}
		p.global_position = Vector2(300, 870)
		p.set_move_vector(Vector2.RIGHT, run_it)
		for i in 90:
			await get_tree().process_frame
			await get_tree().physics_frame
			seen[body.texture.resource_path.get_file()] = true
		var k: String = "run" if run_it else "walk"
		var n: int = seen.keys().filter(func(x: String) -> bool: return x.contains("_" + k)).size()
		check(n == 8, "%s動作 8 格輪流播放 (%d)" % ["跑步" if run_it else "走路", n])
	# 上下走遍整個面，不會走出地板
	var ys: Array = []
	var scales: Array = []
	for d in [Vector2.UP, Vector2.DOWN]:
		p.set_move_vector(d)
		await wait(2.2)
		ys.append(p.global_position.y)
		scales.append(body.scale.x)
	p.set_move_vector(Vector2.ZERO)
	check(ys[1] - ys[0] > 340.0 and ys[0] >= FloorPlane.TOP - 1.0 and ys[1] <= FloorPlane.BOTTOM + 1.0, "縱深可走 %.0f px（%.0f～%.0f）" % [ys[1] - ys[0], ys[0], ys[1]])
	check(scales[1] / scales[0] > 1.2, "近大遠小 %.2f 倍" % (scales[1] / scales[0]))
	# 同一枝箭：站著中箭，往上走一步就閃掉
	var got: Array = []
	for dodge in [false, true]:
		p._invuln.clear()
		p.invulnerable = false
		p.hp = p.max_hp
		p.state_machine.transition_to("Idle")
		p.global_position = Vector2(700, 900)
		var e: Enemy25D = load("res://scenes/enemy.tscn").instantiate()
		e.set_meta("kind", "mogong")
		st.add_child(e)
		await frames(2)
		await get_tree().process_frame
		await get_tree().process_frame
		e.set_physics_process(false)
		e.global_position = Vector2(1300, 900)
		e.set_facing(-1)
		e._atk = e.kit["atk"][0]
		e._shoot(e._atk["s"])
		if dodge:
			p.set_move_vector(Vector2.UP)
		await wait(1.0)
		p.set_move_vector(Vector2.ZERO)
		got.append(p.hp < p.max_hp)
		e.free()
	check(got == [true, false], "箭矢：站著會中，換一條縱深就閃掉 %s" % str(got))
	# 一波敵人會散開成一個面，並且左右都有人
	for z in st.zones:
		z.cleared = false
	p.set_invuln(&"test", true)
	st.zones[0].start()
	p.global_position = Vector2(960, 870)
	var spread: float = 0.0
	var both: int = 0
	for i in 60 * 12:
		await get_tree().physics_frame
		var es: Array = enemies()
		if es.size() < 2:
			continue
		var lo: float = INF
		var hi: float = -INF
		var l: int = 0
		var r: int = 0
		for e in es:
			lo = minf(lo, e.global_position.y)
			hi = maxf(hi, e.global_position.y)
			if e.global_position.x < p.global_position.x: l += 1
			else: r += 1
		spread = maxf(spread, hi - lo)
		if l > 0 and r > 0:
			both += 1
	check(spread > 120.0, "敵人縱深散開 %.0f px" % spread)
	check(both > 120, "敵人會左右包抄 (%d 影格)" % both)
