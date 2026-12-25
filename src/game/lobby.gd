extends Control
## 雙人連線大廳（最多 2 人・同 Wi-Fi 區網即時共鬥）。

var _status_lbl: Label
var _room_lbl: Label
var _p1_lbl: Label
var _p2_lbl: Label
var _ip_edit: LineEdit
var _rooms_box: VBoxContainer
var _start_btn: Button
var _found_ips: Dictionary = {}
var _local_char_idx: int = 0

func _ready() -> void:
	UiKit.center_design(self)
	UiKit.paper_background(self)
	add_child(ScrollingLandscape.new(16.0))
	AudioManager.play_bgm("bgm_title")
	_local_char_idx = GameData.selected

	var wash := ColorRect.new()
	wash.color = Color(0.95, 0.93, 0.88, 0.62)
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wash)
	UiKit.cover_viewport(wash)

	var title_lbl: Label = UiKit.styled_label("雙人區網共鬥（最多 2 人）", 86, Color(0.08, 0.08, 0.10), Color(0.97, 0.95, 0.90, 0.95), 8, true)
	title_lbl.position = Vector2(160, 48)
	title_lbl.size = Vector2(1600, 120)
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title_lbl)

	_status_lbl = UiKit.styled_label("請選擇建立房間，或掃描／輸入房主區網 IP 加入", 36, Color(0.16, 0.14, 0.12), Color(0.98, 0.96, 0.91, 0.95), 5, false)
	_status_lbl.position = Vector2(160, 172)
	_status_lbl.size = Vector2(1600, 56)
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_status_lbl)

	# 左側：開房與加入操作
	var left := VBoxContainer.new()
	left.position = Vector2(140, 260)
	left.size = Vector2(760, 680)
	left.add_theme_constant_override("separation", 22)
	add_child(left)

	var host_btn: Button = UiKit.button("建立雙人房間（同 Wi-Fi）", 38)
	host_btn.custom_minimum_size = Vector2(560, 82)
	host_btn.pressed.connect(_on_host_pressed)
	left.add_child(host_btn)

	var scan_btn: Button = UiKit.button("掃描區網房間", 36)
	scan_btn.custom_minimum_size = Vector2(560, 76)
	scan_btn.pressed.connect(_on_scan_pressed)
	left.add_child(scan_btn)

	var ip_row := HBoxContainer.new()
	ip_row.add_theme_constant_override("separation", 16)
	left.add_child(ip_row)
	_ip_edit = LineEdit.new()
	_ip_edit.placeholder_text = "輸入房主 IP（例：192.168.1.10）"
	_ip_edit.custom_minimum_size = Vector2(400, 68)
	_ip_edit.add_theme_font_override("font", UiKit.font())
	_ip_edit.add_theme_font_size_override("font_size", 30)
	ip_row.add_child(_ip_edit)
	var join_btn: Button = UiKit.button("加入", 34)
	join_btn.custom_minimum_size = Vector2(144, 68)
	join_btn.pressed.connect(func() -> void:
		var ip: String = _ip_edit.text.strip_edges()
		if ip != "":
			_join_ip(ip))
	ip_row.add_child(join_btn)

	var list_title: Label = UiKit.styled_label("掃描到的區網房間：", 32, Color(0.14, 0.14, 0.16), Color(0.98, 0.96, 0.90, 0.9), 4, false)
	left.add_child(list_title)

	_rooms_box = VBoxContainer.new()
	_rooms_box.add_theme_constant_override("separation", 12)
	left.add_child(_rooms_box)

	# 右側：房間資訊、2 人席位、切換俠客、出發
	var right := VBoxContainer.new()
	right.position = Vector2(1020, 260)
	right.size = Vector2(760, 680)
	right.add_theme_constant_override("separation", 24)
	add_child(right)

	_room_lbl = UiKit.styled_label("尚未連線（人數 0/2）", 38, Color(0.62, 0.12, 0.10), Color(0.98, 0.96, 0.90, 0.95), 5, false)
	right.add_child(_room_lbl)

	_p1_lbl = UiKit.styled_label("1P 房主：等待加入...", 36, Color(0.12, 0.12, 0.15), Color(0.98, 0.96, 0.90, 0.95), 4, false)
	right.add_child(_p1_lbl)

	_p2_lbl = UiKit.styled_label("2P 隊友：空位（可單人先發或等好友加入）", 36, Color(0.18, 0.18, 0.22), Color(0.98, 0.96, 0.90, 0.95), 4, false)
	right.add_child(_p2_lbl)

	var char_btn: Button = UiKit.button("切換我的俠客：" + String(GameData.characters[_local_char_idx]["name"]), 36)
	char_btn.custom_minimum_size = Vector2(560, 78)
	char_btn.pressed.connect(func() -> void:
		_local_char_idx = (_local_char_idx + 1) % GameData.characters.size()
		var cid: String = String(GameData.characters[_local_char_idx]["id"])
		var cname: String = String(GameData.characters[_local_char_idx]["name"])
		GameData.selected = _local_char_idx
		char_btn.text = "切換我的俠客：" + cname
		if NetworkManager.is_online():
			NetworkManager.select_character(cid))
	right.add_child(char_btn)

	_start_btn = UiKit.button("出發闖關", 44)
	_start_btn.custom_minimum_size = Vector2(560, 92)
	_start_btn.disabled = true
	_start_btn.set_meta("sound", "start")
	_start_btn.pressed.connect(func() -> void:
		if NetworkManager.is_authority():
			NetworkManager.host_start_game())
	right.add_child(_start_btn)

	var back_btn: Button = UiKit.button("返回首頁", 34)
	back_btn.custom_minimum_size = Vector2(280, 70)
	back_btn.position = Vector2(140, 960)
	back_btn.set_meta("sound", "ui_back")
	back_btn.pressed.connect(func() -> void:
		NetworkManager.leave()
		get_tree().change_scene_to_file("res://scenes/title.tscn"))
	add_child(back_btn)

	NetworkManager.room_found.connect(_on_room_found)
	NetworkManager.lobby_updated.connect(_on_lobby_updated)
	NetworkManager.connection_failed.connect(_on_conn_failed)
	NetworkManager.game_started.connect(_on_game_started)
	multiplayer.connected_to_server.connect(_on_joined)

## 加入房間後馬上告訴房主自己選了誰。
func _on_joined() -> void:
	_status_lbl.text = "已加入房間，等房主按「出發闖關」"
	NetworkManager.select_character(String(GameData.characters[_local_char_idx]["id"]))

func _exit_tree() -> void:
	if multiplayer.connected_to_server.is_connected(_on_joined):
		multiplayer.connected_to_server.disconnect(_on_joined)
	if NetworkManager.room_found.is_connected(_on_room_found):
		NetworkManager.room_found.disconnect(_on_room_found)
	if NetworkManager.lobby_updated.is_connected(_on_lobby_updated):
		NetworkManager.lobby_updated.disconnect(_on_lobby_updated)
	if NetworkManager.connection_failed.is_connected(_on_conn_failed):
		NetworkManager.connection_failed.disconnect(_on_conn_failed)
	if NetworkManager.game_started.is_connected(_on_game_started):
		NetworkManager.game_started.disconnect(_on_game_started)

func _get_lan_ip() -> String:
	for ip in IP.get_local_addresses():
		if ip.begins_with("192.168.") or ip.begins_with("10.") or ip.begins_with("172."):
			return ip
	return "127.0.0.1"

func _on_host_pressed() -> void:
	NetworkManager.leave()
	var err: Error = NetworkManager.host_lan("水墨雙人房")
	if err == OK:
		var cid: String = String(GameData.characters[_local_char_idx]["id"])
		NetworkManager.select_character(cid)
		_status_lbl.text = "已建立區網房間！請隊友連同 Wi-Fi 掃描或輸入 IP：%s" % _get_lan_ip()
		_start_btn.disabled = false

func _on_scan_pressed() -> void:
	_found_ips.clear()
	for ch in _rooms_box.get_children():
		ch.queue_free()
	NetworkManager.scan_lan()
	_status_lbl.text = "正在掃描同 Wi-Fi 區網房間（最多 2 人）..."

func _on_room_found(info: Dictionary) -> void:
	var ip: String = String(info.get("ip", ""))
	if ip == "" or _found_ips.has(ip):
		return
	_found_ips[ip] = true
	var pcount: int = int(info.get("players", 1))
	var b: Button = UiKit.button("%s（%s）[%d/2]" % [String(info.get("room", "水墨房間")), ip, pcount], 30)
	b.custom_minimum_size = Vector2(560, 68)
	b.disabled = pcount >= NetworkManager.MAX_PLAYERS
	b.pressed.connect(func() -> void: _join_ip(ip))
	_rooms_box.add_child(b)

func _join_ip(ip: String) -> void:
	NetworkManager.leave()
	var err: Error = NetworkManager.join_lan(ip)
	if err == OK:
		_status_lbl.text = "正在連線至 %s..." % ip
		_start_btn.disabled = true

func _on_conn_failed(reason: String) -> void:
	_status_lbl.text = "連線提示：" + reason

func _on_lobby_updated(players: Dictionary) -> void:
	var ids: Array = players.keys()
	ids.sort()
	_room_lbl.text = "房間 %s（人數 %d/%d・IP %s）" % [NetworkManager.room_code, ids.size(), NetworkManager.MAX_PLAYERS, _get_lan_ip()]
	if ids.size() >= 1:
		var p1: Dictionary = players[ids[0]]
		_p1_lbl.text = "1P 房主：%s（%s）" % [String(p1.get("name", "玩家1")), _char_label(String(p1.get("character", "")))]
	else:
		_p1_lbl.text = "1P 房主：等待加入..."
	if ids.size() >= 2:
		var p2: Dictionary = players[ids[1]]
		_p2_lbl.text = "2P 隊友：%s（%s）" % [String(p2.get("name", "玩家2")), _char_label(String(p2.get("character", "")))]
	else:
		_p2_lbl.text = "2P 隊友：等待加入（最多 2 人）"
	_start_btn.disabled = not NetworkManager.is_authority()

func _char_label(cid: String) -> String:
	for c in GameData.characters:
		if String(c["id"]) == cid:
			return String(c["name"])
	return "青嵐"

func _on_game_started() -> void:
	get_tree().change_scene_to_file("res://scenes/stage.tscn")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		NetworkManager.leave()
		get_tree().change_scene_to_file("res://scenes/title.tscn")
