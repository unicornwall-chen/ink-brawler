class_name WakeUpState
extends State
## 起身，期間短暫無敵避免被壓起身。

var _t: float = 0.0
const DUR: float = 0.45
const INVULN_AFTER: float = 0.4

func enter(_msg: Dictionary = {}) -> void:
	_t = 0.0
	actor.set_invuln(&"wakeup", true)
	actor.ground_velocity = Vector2.ZERO
	actor.play_anim("wakeup")

func physics_update(delta: float) -> void:
	_t += delta
	if _t >= DUR:
		fsm.transition_to("Idle")

func exit() -> void:
	actor.set_invuln(&"wakeup", true, INVULN_AFTER)
