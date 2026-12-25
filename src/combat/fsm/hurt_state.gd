class_name HurtState
extends State

var _t: float = 0.0
var _dur: float = 0.3
var _held: bool = false

func enter(msg: Dictionary = {}) -> void:
	_t = 0.0
	_dur = float(msg.get("duration", 0.3))
	_held = bool(msg.get("held", false))
	actor.move_input = Vector2.ZERO
	actor.play_anim("hurt")
	fsm.disable_hitbox()

func physics_update(delta: float) -> void:
	_t += delta
	if _held:
		return
	if _t >= _dur and actor.is_on_ground():
		fsm.transition_to("Idle")
	elif _t >= _dur and not actor.is_on_ground():
		fsm.transition_to("Knockdown")
