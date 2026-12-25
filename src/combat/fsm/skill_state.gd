class_name SkillState
extends State
## 絕技：內容由 HeroKit.make_skill 依角色決定。

var move: HeroMove

func enter(_msg: Dictionary = {}) -> void:
	var p: Player25D = actor as Player25D
	actor.move_input = Vector2.ZERO
	if p == null:
		fsm.transition_to("Idle")
		return
	if absf(p.held_direction().x) > 0.3:
		p.set_facing(int(signf(p.held_direction().x)))
	actor.qi = maxf(0.0, actor.qi - HeroKit.skill_cost(p.hero_id))
	move = HeroKit.make_skill(p)
	AudioManager.sfx("skill", -2.0)
	AudioManager.voice(p, p.hero_id + "_skill", 1.0, true, 1.5)
	move.start()
	Fx.label(Fx.parent_of(actor), actor.global_position, 290.0 + actor.z_height, move.move_name, Fx.HERO_COLOR.get(p.hero_id, Color.WHITE).lightened(0.72), 48)

func pose() -> String:
	return move.pose if move else "skill"

func physics_update(delta: float) -> void:
	if move == null or move.tick(delta):
		fsm.transition_to("Idle")

func handle_action(action: StringName) -> bool:
	return action == &"ultimate" and move != null and move.t > 0.3 and fsm.try_ultimate()

func exit() -> void:
	if move:
		move.stop()
		move = null
	fsm.disable_hitbox()
