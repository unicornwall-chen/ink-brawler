class_name IdleState
extends State

func enter(_msg: Dictionary = {}) -> void:
	actor.move_input = Vector2.ZERO
	actor.is_running = false
	actor.play_anim("idle")

func physics_update(_delta: float) -> void:
	if not actor.alive:
		return
	if actor.move_input.length() > 0.1:
		fsm.transition_to("Run" if actor.is_running else "Move")

func handle_action(action: StringName) -> bool:
	return LocomotionActions.handle(self, action)
