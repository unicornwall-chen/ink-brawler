extends Node
## NetworkManager（Autoload）：最多 2 人即時連線共鬥，房主權威制。
## 模式 A：同 Wi-Fi，ENet + UDP 廣播自動掃描房間。
## 模式 B：跨網際網路，統一介面切換 WebSocket 中繼（房號）或 WebRTC（需另裝 webrtc-native 外掛與信令）。

signal room_found(info: Dictionary)          # 區網掃描到的房間
signal player_joined(peer_id: int, info: Dictionary)
signal player_left(peer_id: int)
signal lobby_updated(players: Dictionary)
signal character_selected(peer_id: int, character_id: String)
signal all_ready()
signal game_started()
signal connection_failed(reason: String)
signal peer_takeover_started(peer_id: int)
signal peer_reconnected(peer_id: int)

enum Mode { OFFLINE, LAN_HOST, LAN_CLIENT, RELAY_HOST, RELAY_CLIENT }

const GAME_PORT: int = 27888
const DISCOVERY_PORT: int = 27889
const MAX_PLAYERS: int = 2
const SYNC_HZ: int = 20
const TAKEOVER_SECONDS: float = 15.0
const ROOM_CODE_CHARS: String = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"

var mode: Mode = Mode.OFFLINE
var room_code: String = ""
var relay_url: String = "wss://relay.example.invalid"   # 部署中繼伺服器後填入
var players: Dictionary = {}   # peer_id -> {name, character, ready, connected}
var _udp: PacketPeerUDP
var _broadcast_timer: float = 0.0
var _scanning: bool = false
var _hosting: bool = false
var _takeover: Dictionary = {}  # peer_id -> seconds left
var _room_name: String = "水墨房間"

func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_ok)
	multiplayer.connection_failed.connect(func() -> void: connection_failed.emit("連線失敗"))
	multiplayer.server_disconnected.connect(func() -> void: connection_failed.emit("房主已離線"))

## 單機或房主才做權威運算。
func is_authority() -> bool:
	if mode == Mode.OFFLINE or multiplayer.multiplayer_peer == null:
		return true
	if multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		return true
	return multiplayer.is_server()

func is_online() -> bool:
	return mode != Mode.OFFLINE

# ---------------- 模式 A：區網 ----------------
func host_lan(room_name: String = "水墨房間") -> Error:
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	var err: Error = peer.create_server(GAME_PORT, MAX_PLAYERS - 1)
	if err != OK:
		connection_failed.emit("無法建立區網房間")
		return err
	multiplayer.multiplayer_peer = peer
	mode = Mode.LAN_HOST
	_hosting = true
	_room_name = room_name
	room_code = generate_room_code()
	_register_self()
	_udp = PacketPeerUDP.new()
	_udp.set_broadcast_enabled(true)
	_udp.bind(0)
	return OK

func scan_lan() -> void:
	_scanning = true
	if _udp:
		_udp.close()
	_udp = PacketPeerUDP.new()
	var err: Error = _udp.bind(DISCOVERY_PORT)
	if err != OK:
		connection_failed.emit("無法開啟區網掃描")

func stop_scan() -> void:
	_scanning = false

func join_lan(ip: String) -> Error:
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	var err: Error = peer.create_client(ip, GAME_PORT)
	if err != OK:
		connection_failed.emit("無法加入 " + ip)
		return err
	multiplayer.multiplayer_peer = peer
	mode = Mode.LAN_CLIENT
	stop_scan()
	return OK

# ---------------- 模式 B：中繼房號 ----------------
func generate_room_code() -> String:
	var s: String = ""
	for i in 4:
		s += ROOM_CODE_CHARS[randi() % ROOM_CODE_CHARS.length()]
	return s

## QR Code 內容：客戶端掃碼後直接解析房號與中繼位址。
func room_qr_payload() -> String:
	return "inkroom://%s?relay=%s" % [room_code, relay_url.uri_encode()]

static func parse_qr_payload(payload: String) -> Dictionary:
	var out: Dictionary = {"code": "", "relay": ""}
	if not payload.begins_with("inkroom://"):
		return out
	var rest: String = payload.substr(10)
	var parts: PackedStringArray = rest.split("?relay=")
	out["code"] = parts[0]
	if parts.size() > 1:
		out["relay"] = parts[1].uri_decode()
	return out

## 以 WebSocket 連到中繼。中繼伺服器需依第一則訊息把同一房號的連線互相轉送；
## 這裡送出的 hello 交給中繼處理。Godot 端仍是房主權威。
func host_relay(url: String = "") -> Error:
	if url != "":
		relay_url = url
	var peer: WebSocketMultiplayerPeer = WebSocketMultiplayerPeer.new()
	var err: Error = peer.create_client(relay_url)
	if err != OK:
		connection_failed.emit("無法連上中繼伺服器")
		return err
	multiplayer.multiplayer_peer = peer
	mode = Mode.RELAY_HOST
	room_code = generate_room_code()
	_register_self()
	return OK

func join_relay(code: String, url: String = "") -> Error:
	if url != "":
		relay_url = url
	var peer: WebSocketMultiplayerPeer = WebSocketMultiplayerPeer.new()
	var err: Error = peer.create_client(relay_url)
	if err != OK:
		connection_failed.emit("無法連上中繼伺服器")
		return err
	multiplayer.multiplayer_peer = peer
	mode = Mode.RELAY_CLIENT
	room_code = code
	return OK

func relay_hello() -> Dictionary:
	return {"t": "host" if mode == Mode.RELAY_HOST else "join", "room": room_code}

# ---------------- 大廳與選角 ----------------
func _register_self() -> void:
	players[multiplayer.get_unique_id()] = {"name": "玩家", "character": "", "ready": false, "connected": true}
	AIManager.player_count = players.size()
	lobby_updated.emit(players)

func _on_peer_connected(id: int) -> void:
	if multiplayer.is_server():
		players[id] = {"name": "玩家%d" % id, "character": "", "ready": false, "connected": true}
		_sync_lobby.rpc(players)
	player_joined.emit(id, players.get(id, {}))

func _on_peer_disconnected(id: int) -> void:
	if players.has(id):
		players[id]["connected"] = false
	_takeover[id] = TAKEOVER_SECONDS
	peer_takeover_started.emit(id)
	player_left.emit(id)

func _on_connected_ok() -> void:
	_register_self()
	_hello.rpc_id(1, {"name": "玩家"})

@rpc("any_peer", "reliable")
func _hello(info: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	var id: int = multiplayer.get_remote_sender_id()
	if players.size() >= MAX_PLAYERS and not players.has(id):
		multiplayer.multiplayer_peer.disconnect_peer(id)
		return
	players[id] = {"name": str(info.get("name", "玩家")), "character": "", "ready": false, "connected": true}
	AIManager.player_count = players.size()
	_sync_lobby.rpc(players)

@rpc("authority", "reliable", "call_local")
func _sync_lobby(data: Dictionary) -> void:
	players = data
	AIManager.player_count = maxi(1, players.size())
	lobby_updated.emit(players)

func select_character(character_id: String) -> void:
	_select.rpc_id(1, character_id)

@rpc("any_peer", "call_local", "reliable")
func _select(character_id: String) -> void:
	if not multiplayer.is_server():
		return
	var id: int = multiplayer.get_remote_sender_id()
	if id == 0:
		id = 1
	if players.has(id):
		players[id]["character"] = character_id
	character_selected.emit(id, character_id)
	_sync_lobby.rpc(players)

func set_ready(r: bool) -> void:
	_ready_rpc.rpc_id(1, r)

@rpc("any_peer", "call_local", "reliable")
func _ready_rpc(r: bool) -> void:
	if not multiplayer.is_server():
		return
	var id: int = multiplayer.get_remote_sender_id()
	if id == 0:
		id = 1
	if players.has(id):
		players[id]["ready"] = r
	_sync_lobby.rpc(players)
	for pid in players:
		if not players[pid]["ready"]:
			return
	all_ready.emit()
	_start.rpc()

func host_start_game() -> void:
	if is_authority():
		_start.rpc()

@rpc("authority", "reliable", "call_local")
func _start() -> void:
	game_started.emit()

# ---------------- 斷線接管與重連 ----------------
func _process(delta: float) -> void:
	if _hosting and _udp:
		_broadcast_timer -= delta
		if _broadcast_timer <= 0.0:
			_broadcast_timer = 1.0
			var msg: Dictionary = {"room": _room_name, "code": room_code, "port": GAME_PORT, "players": players.size()}
			_udp.set_dest_address("255.255.255.255", DISCOVERY_PORT)
			_udp.put_packet(JSON.stringify(msg).to_utf8_buffer())
	if _scanning and _udp:
		while _udp.get_available_packet_count() > 0:
			var pkt: PackedByteArray = _udp.get_packet()
			var ip: String = _udp.get_packet_ip()
			var parsed: Variant = JSON.parse_string(pkt.get_string_from_utf8())
			if parsed is Dictionary:
				var info: Dictionary = parsed
				info["ip"] = ip
				room_found.emit(info)
	for id in _takeover.keys():
		_takeover[id] = float(_takeover[id]) - delta
		if float(_takeover[id]) <= 0.0:
			_takeover.erase(id)
			players.erase(id)
			AIManager.player_count = maxi(1, players.size())

## 房主在接管期間讓角色跟著最近的隊友。回傳 true 表示該角色目前由 AI 接管。
func is_taken_over(peer_id: int) -> bool:
	return _takeover.has(peer_id)

func mark_reconnected(peer_id: int) -> void:
	_takeover.erase(peer_id)
	if players.has(peer_id):
		players[peer_id]["connected"] = true
	peer_reconnected.emit(peer_id)

func leave() -> void:
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	mode = Mode.OFFLINE
	_hosting = false
	_scanning = false
	if _udp:
		_udp.close()
		_udp = null
	players.clear()
