class_name LocomotionActions
extends RefCounted
## Idle / Move / Run 共用的指令處理。

static func handle(st: State, action: StringName) -> bool:
	var fsm: StateMachine = st.fsm
	var actor: Actor25D = st.actor
	if not actor.alive:
		return false
	match action:
		&"attack":
			var grab_target: Actor25D = GrabThrowState.find_grab_target(actor)
			if grab_target:
				fsm.transition_to("GrabThrow", {"target": grab_target})
			else:
				fsm.transition_to("AttackCombo", {"index": 0})
			return true
		&"jump":
			fsm.transition_to("Jump")
			return true
		&"skill":
			return fsm.try_skill()
		&"ultimate":
			return fsm.try_ultimate()
	return false
