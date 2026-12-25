extends TestBase
## 流程：死亡接關、倒數結束、重新開始、對話、存檔續玩、暫停、台詞、立繪。

func _kill_player_naturally(st: Node) -> int:
	var p: Player25D = st.player
	p.global_position = Vector2(1100, 900)
	p.hp = 12
	var t: int = 0
	while p.alive and t < 3600:
		await get_tree().physics_frame
		t += 1
	return t

func run() -> void:
	SaveGame.has_progress = false
	# 對話一次一句
	Engine.set_meta("story_mode", "prologue")
	await go("res://scenes/story.tscn")
	await click()
	check(scene().index == 1, "滑鼠點一下前進一句 (%d)" % scene().index)
	await tap()
	check(scene().index == 2, "手指點一下前進一句 (%d)" % scene().index)
	# 自然被打死 → 倒地 → 接關
	GameData.reset_run()
	GameData.selected = 0
	await go("res://scenes/stage.tscn", 0.6)
	var st: Node = scene()
	await _kill_player_naturally(st)
	check(not st.player.alive, "玩家被敵人打倒")
	await wait(1.0)
	check(st.player.state_machine.current_name() == "Knockdown", "進入倒地狀態")
	check(st.continue_label.text.begins_with("接關"), "出現接關倒數")
	var before: int = ContinueSystem.continues_left
	st.mobile_hud.button_pressed.emit(&"attack")
	await wait(0.5)
	check(st.player.alive and ContinueSystem.continues_left == before - 1, "按攻擊鍵接關成功")
	await wait(3.6)
	check(not st.player.invulnerable and st.player.hurtbox.monitoring, "接關無敵時間正常結束")
	# 不接關 → 遊戲結束 → 標題
	await _kill_player_naturally(st)
	await wait(11.0)
	check(st.continue_label.text == "遊戲結束", "倒數走完顯示遊戲結束")
	await wait(5.5)
	check(scene_name() == "title.tscn", "遊戲結束回標題 (%s)" % scene_name())
	# 三種殘留狀態下重新開始都要從序章開始
	for m in ["prologue", "intro", "outro"]:
		Engine.set_meta("story_mode", m)
		GameData.stage_index = 10 if m == "outro" else 3
		await go("res://scenes/title.tscn")
		await press_button("開始闖關")
		check(scene_name() == "story.tscn" and scene().heading.text == "序章" and GameData.stage_index == 0, "殘留 %s 時重新開始回到序章" % m)
	for i in 4:
		await click()
	await wait(0.3)
	check(scene_name() == "select.tscn", "序章後可以選角")
	# 存檔續玩
	GameData.selected = 3
	GameData.stage_index = 4
	GameData.score = 1234
	Engine.set_meta("story_mode", "intro")
	await go("res://scenes/story.tscn")
	GameData.reset_run()
	GameData.selected = 0
	SaveGame.has_progress = false
	SaveGame.load_file()
	await go("res://scenes/title.tscn")
	var ok: bool = await press_button("繼續第 5 關")
	check(ok and GameData.stage_index == 4 and GameData.selected == 3 and GameData.score == 1234, "關掉重開後可從第 5 關繼續")
	check(scene_name() == "story.tscn" and scene().heading.text.begins_with("第五關"), "續玩進到第五關劇情")
	# 暫停
	await go("res://scenes/stage.tscn", 0.6)
	st = scene()
	var x0: float = st.player.global_position.x
	st.player.set_move_vector(Vector2.RIGHT)
	st.open_pause()
	await wait(0.6)
	check(get_tree().paused and absf(st.player.global_position.x - x0) < 12.0, "暫停時角色停住")
	st.pause_panel.close()
	await wait(0.5)
	check(not get_tree().paused and st.pause_panel == null, "繼續遊戲")
	GameData.score += 500
	st.open_pause()
	st.pause_panel.restart_requested.emit()
	await wait(0.6)
	check(scene_name() == "stage.tscn" and scene() != st and not get_tree().paused and GameData.score == 1234, "重新挑戰本關，分數還原")
	scene().open_pause()
	scene().pause_panel.quit_requested.emit()
	await wait(0.6)
	check(scene_name() == "title.tscn" and not get_tree().paused, "暫停選單回標題")
	# 台詞不自問自答、每位說話者都有立繪
	var bad: int = 0
	var missing: Dictionary = {}
	for h in GameData.characters.size():
		GameData.selected = h
		for s in GameData.stages:
			for part in ["intro", "outro"]:
				var ls: Array = GameData.resolve_lines(s[part])
				for i in ls.size():
					if i > 0 and ls[i][0] == ls[i - 1][0] and ls[i][0] != "旁白":
						bad += 1
					if ls[i][0] != "旁白" and not ResourceLoader.exists(GameData.portrait_path(ls[i][0])):
						missing[ls[i][0]] = true
					if String(ls[i][1]).contains("{") or String(ls[i][0]).contains("{"):
						bad += 1
	check(bad == 0, "六位角色的台詞都沒有自己接自己的話")
	check(missing.is_empty(), "說話者都有立繪 %s" % str(missing.keys()))
	# 結局清掉續玩進度
	GameData.score = 99999
	await go("res://scenes/ending.tscn")
	check(not SaveGame.has_progress and SaveGame.best_score >= 99999, "破關後清除續玩、記下最高分")
	await press_button("回到標題")
	await press_button("開始闖關")
	check(scene().heading.text == "序章", "破關後重新開始從序章開始")
