class_name PlayerNetSync
extends Node
## 玩家同步輔助：本地立即反應；把輸入狀態以 unreliable_ordered RPC 送給房主；
## 房主以 20Hz 同步精簡欄位，遠端以 60Hz lerp 平滑。
## 搭配 MultiplayerSynchronizer，同步屬性清單：
##   .:global_position, .:z_height, .:facing, .:hp, StateMachine:同步用狀態名（sync_state）

@export var player_path: NodePath = NodePath("..")
var player: Actor25D
var _remote_pos: Vector2
var _remote_z: float = 0.0
var _send_accum: float = 0.0

func _ready() -> void:
	player = get_node(player_path) as Actor25D
	_remote_pos = player.global_position

func _physics_process(delta: float) -> void:
	if not NetworkManager.is_online():
		return
	if player.is_multiplayer_authority():
		return
	# 遠端角色：平滑插值到最新同步值
	player.global_position = player.global_position.lerp(_remote_pos, 1.0 - exp(-18.0 * delta))
	player.z_height = lerpf(player.z_height, _remote_z, 1.0 - exp(-18.0 * delta))

func apply_snapshot(pos: Vector2, z: float, facing: int, hp: float) -> void:
	_remote_pos = pos
	_remote_z = z
	player.facing = facing
	player.hp = hp

@rpc("any_peer", "call_local", "unreliable_ordered")
func send_input(move: Vector2, actions: int, running: bool) -> void:
	if not multiplayer.is_server():
		return
	var sender: int = multiplayer.get_remote_sender_id()
	if sender != player.get_multiplayer_authority() and sender != 0:
		return
	var p: Player25D = player as Player25D
	if p == null:
		return
	p.move_input = move
	p.is_running = running
	var names: Array[StringName] = [&"attack", &"jump", &"skill", &"item", &"ultimate", &"dash"]
	for i in names.size():
		if actions & (1 << i):
			p.press_action(names[i])
