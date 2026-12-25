class_name RunState
extends State

var _step_t: float = 0.0

func enter(_msg: Dictionary = {}) -> void:
	actor.is_running = true
	_step_t = 0.0
	actor.play_anim("run")

func physics_update(delta: float) -> void:
	_step_t -= delta
	if _step_t <= 0.0 and actor is Player25D:
		_step_t = 0.24
		AudioManager.sfx("step", -4.0)
	if actor is Player25D and actor.move_input.x != 0.0:      # 敵人對峙、後退時要面向玩家，由 enemy.gd 決定
		actor.set_facing(int(signf(actor.move_input.x)))
	if actor.move_input.length() <= 0.1:
		fsm.transition_to("Idle")

func handle_action(action: StringName) -> bool:
	if action == &"attack" and actor.alive:
		# 奔跑中普攻：衝刺攻擊，直接進第一段並帶前衝
		fsm.transition_to("AttackCombo", {"index": 0, "dash": true})
		return true
	return LocomotionActions.handle(self, action)
