class_name JumpState
extends State
## 跳躍與空中攻擊。鐵筆下墜重擊、燕子俯衝、墨影撐傘緩降，其餘為空中斬擊。

var _air_attacked: bool = false
var _style: String = ""

func enter(_msg: Dictionary = {}) -> void:
	actor.jump()
	_air_attacked = false
	_style = ""
	actor.play_anim("jump")
	if actor is Player25D:
		AudioManager.sfx("jump")

func pose() -> String:
	if not _air_attacked:
		return "jump"
	return "atk4" if _style == "plunge" else ("atk3" if _style in ["glide", ""] else "atk2")

func physics_update(_delta: float) -> void:
	if actor.move_input.x != 0.0 and not _air_attacked:
		actor.set_facing(int(signf(actor.move_input.x)))
	if _style == "glide" and actor.z_velocity < 0.0:
		actor.gravity_mult = 0.22
	if actor.is_on_ground() and actor.z_velocity <= 0.0:
		if _style == "plunge" and fsm.air_data:
			fsm.disable_hitbox()
			CombatArea.strike(actor, actor.global_position, fsm.air_data, 0, 0.0, true)
			Breakable.break_in_area(actor, actor.global_position, actor.facing, fsm.air_data)
			HeroKit.play_fx(actor, fsm.air_data)
			CombatResolver.shake(fsm.air_data.shake)
		fsm.transition_to("Idle")

func handle_action(action: StringName) -> bool:
	if action == &"attack" and not _air_attacked and fsm.air_data:
		_air_attacked = true
		var s: SkillData = fsm.air_data
		_style = String(s.fx.get("air", ""))
		if actor is Player25D:
			AudioManager.sfx("swing_" + (actor as Player25D).hero_id)
			AudioManager.voice(actor, (actor as Player25D).hero_id + "_atk", 0.6)
		match _style:
			"plunge":
				actor.z_velocity = -1300.0
				actor.temp_armor = true
			"dive":
				actor.z_velocity = -520.0
				actor.ground_velocity.x = 900.0 * float(actor.facing)
				fsm.enable_hitbox(s)
				HeroKit.play_fx(actor, s)
			_:
				fsm.enable_hitbox(s)
				HeroKit.play_fx(actor, s)
		for o in s.projectile.get("list", []):
			InkProjectile.spawn(actor, s, o)
		return true
	return false

func exit() -> void:
	actor.gravity_mult = 1.0
	actor.temp_armor = false
	fsm.disable_hitbox()
