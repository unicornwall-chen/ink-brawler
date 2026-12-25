extends TestBase
## 連線大廳：開兩個程式，一個 -- net host、一個 -- net client。
func run() -> void:
	var role: String = OS.get_cmdline_user_args()[1]
	GameData.selected = 1 if role == "host" else 2
	await go("res://scenes/lobby.tscn", 0.5)
	var lob: Node = scene()
	if role == "host":
		lob._on_host_pressed()
	else:
		await wait(1.5)
		lob._join_ip("127.0.0.1")
	await wait(4.0)
	check(lob._p1_lbl.text.contains("鐵筆") and lob._p2_lbl.text.contains("燕子"), "%s 看到的席位：%s／%s" % [role, lob._p1_lbl.text, lob._p2_lbl.text])
	if role == "host":
		await wait(3.0)
		NetworkManager.host_start_game()
	await wait(5.0)
	check(scene_name() == "stage.tscn" and scene().all_players.size() == 2, role + " 進到關卡，場上兩人")
