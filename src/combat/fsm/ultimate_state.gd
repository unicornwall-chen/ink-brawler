class_name UltimateState
extends State
## 無雙奧義：壓暗背景、滑入立繪，內容由 HeroKit.make_ultimate 依角色決定。全程無敵。

signal cut_in_started(title: String, actor: Actor25D)
signal cut_in_finished()

var move: HeroMove

func enter(_msg: Dictionary = {}) -> void:
	var p: Player25D = actor as Player25D
	actor.move_input = Vector2.ZERO
	if p == null:
		fsm.transition_to("Idle")
		return
	actor.ult = 0.0
	actor.ground_velocity = Vector2.ZERO
	actor.set_invuln(&"ultimate", true)
	move = HeroKit.make_ultimate(p)
	move.start()
	AudioManager.sfx("ult_charge")
	AudioManager.voice(p, p.hero_id + "_ult", 1.6, true, 3.0)
	actor.get_tree().call_group("ink_screen_fx", "play_ultimate", actor, 0.18)
	cut_in_started.emit(move.move_name, actor)

func pose() -> String:
	return move.pose if move else "ult"

func physics_update(delta: float) -> void:
	if move == null or move.tick(delta):
		fsm.transition_to("Idle")

func exit() -> void:
	if move:
		move.stop()
		move = null
	actor.set_invuln(&"ultimate", true, 0.4)
	actor.get_tree().call_group("ink_screen_fx", "end_ultimate", 0.35)
	cut_in_finished.emit()
