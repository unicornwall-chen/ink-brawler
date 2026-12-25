class_name MoveState
extends State

func enter(_msg: Dictionary = {}) -> void:
	actor.is_running = false
	actor.play_anim("walk")

func physics_update(_delta: float) -> void:
	if actor is Player25D and actor.move_input.x != 0.0:      # 敵人對峙、後退時要面向玩家，由 enemy.gd 決定
		actor.set_facing(int(signf(actor.move_input.x)))
	if actor.move_input.length() <= 0.1:
		fsm.transition_to("Idle")
	elif actor.is_running:
		fsm.transition_to("Run")

func handle_action(action: StringName) -> bool:
	return LocomotionActions.handle(self, action)
