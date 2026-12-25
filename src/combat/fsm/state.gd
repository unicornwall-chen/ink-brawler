class_name State
extends Node
## 狀態節點基底。名稱即狀態名（Idle、Move…）。

var actor: Actor25D
var fsm: StateMachine

func enter(_msg: Dictionary = {}) -> void:
	pass

func exit() -> void:
	pass

func physics_update(_delta: float) -> void:
	pass

func handle_action(_action: StringName) -> bool:
	return false
