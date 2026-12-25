extends Node2D
## 測試關卡：玩家 + 戰鬥區波次。鍵盤：方向鍵移動、J 普攻、K 跳躍、L 絕技、U 法寶、I 無雙、Enter 接關。

@onready var zone: EncounterZone = $Stage/EncounterZone
@onready var player: Player25D = $Stage/Player
@onready var label: Label = $HUD/Info

func _ready() -> void:
	_bind_keys()
	var enemy: PackedScene = load("res://scenes/enemy.tscn")
	zone.camera_path = NodePath("../../Camera")
	zone.spawn_parent_path = NodePath("..")
	zone.lock_left = 0
	zone.lock_right = 1280
	zone.add_wave(enemy, 3, EncounterZone.SpawnSide.RIGHT)
	zone.add_wave(enemy, 2, EncounterZone.SpawnSide.LEFT)
	zone.go_arrow_requested.connect(func() -> void: label.text = "前進！GO")
	ContinueSystem.reset(5)
	player.qi = 100.0

func _bind_keys() -> void:
	var m: Dictionary = {"move_left": KEY_LEFT, "move_right": KEY_RIGHT, "move_up": KEY_UP, "move_down": KEY_DOWN,
		"attack": KEY_J, "jump": KEY_K, "skill": KEY_L, "item": KEY_U, "ultimate": KEY_I, "continue": KEY_ENTER}
	for a in m:
		if not InputMap.has_action(a):
			InputMap.add_action(a)
		var ev: InputEventKey = InputEventKey.new()
		ev.physical_keycode = m[a]
		InputMap.action_add_event(a, ev)

func _process(_d: float) -> void:
	if Input.is_action_just_pressed("continue"):
		ContinueSystem.request_continue(player)
	if label.text != "前進！GO":
		label.text = "HP %d  氣 %d  狀態 %s  敵人 %d  令牌 %d/%d" % [int(player.hp), int(player.qi), player.state_machine.current_name(), get_tree().get_nodes_in_group("enemies").size(), AIManager.holders_count(), AIManager.token_limit()]
