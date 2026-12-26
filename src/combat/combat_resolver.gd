class_name CombatResolver
extends RefCounted
## 統一結算一次命中：格擋、傷害、削韌、擊退、拉扯、暈眩、雙方局部頓幀、特效與音效。
## 多人時只有房主呼叫（見 NetworkManager.is_authority）。

static var camera_shake_callback: Callable = Callable()

## 回傳是否真的打中（被格擋回傳 false）。dir 是擊退方向，0 表示用攻擊者面向。
## 攻擊者可能已經不在場（例如弓手倒下後箭才射到），所以允許 null。
static func resolve_hit(attacker: Actor25D, target: Actor25D, skill: SkillData, dir: int = 0, dmg_scale: float = -1.0, self_stop: bool = true) -> bool:
	if NetworkManager and not NetworkManager.is_authority():
		return false
	var has_attacker: bool = attacker != null and is_instance_valid(attacker)
	if not has_attacker:
		attacker = null
	var d: int = dir if dir != 0 else (attacker.facing if attacker else 1)
	if target.try_block(attacker, skill, d):
		return false
	var scale: float = dmg_scale if dmg_scale >= 0.0 else (attacker.damage_scale if attacker else 1.0)
	var died: bool = target.take_hit(skill.damage() * scale, skill.poise_damage, skill, attacker)
	var armored: bool = target.has_armor()
	var kb: Vector3 = skill.knockback
	if not armored or died:
		if skill.pull > 0.0 and attacker:
			target.pull_to(attacker.global_position + Vector2(skill.pull * float(attacker.facing), 0.0))
		else:
			target.apply_knockback(kb, d)
	if attacker:
		if self_stop:
			attacker.apply_hitstop(mini(skill.hitstop_ms, 90))   # 近身命中才會雙方一起頓
		attacker.add_qi(5.0 if skill.kind == SkillData.Kind.NORMAL else 1.0)
		if skill.kind != SkillData.Kind.ULTIMATE:
			attacker.add_ult(3.0 if skill.kind == SkillData.Kind.NORMAL else 1.6)
			if died:
				attacker.add_ult(3.0)
	target.apply_hitstop(skill.hitstop_ms)
	Fx.hit_spark(target, skill, d)
	if attacker is Player25D and skill.kind == SkillData.Kind.NORMAL:
		match (attacker as Player25D).swing_weapon():
			"weapon_leihuo":
				Fx.bolt(Fx.parent_of(target), target.global_position)
				AudioManager.sfx("thunder", -5.0, 1.2)
			"weapon_greatsword":
				Fx.ground_ring(Fx.parent_of(target), target.global_position, 130.0, Color(1.0, 0.86, 0.5, 0.8), 0.25)
				shake(10.0)
	if skill.shake > 0.0:
		shake(skill.shake)
	else:
		shake(clampf(float(skill.hitstop_ms) / 12.0, 2.0, 9.0))
	_play_hit_sound(target, skill, kb, died)
	if died:
		# 陣亡也要進倒地狀態：玩家由此觸發接關，敵人由此播倒地圖
		if target.state_machine:
			target.state_machine.transition_to("Knockdown", {"dead": true})
		return true
	var sm: StateMachine = target.state_machine
	if sm and not armored:
		var knockdown: bool = skill.causes_knockdown or target.poise_just_broke or kb.z > 0.0
		if skill.stun > 0.0 and not knockdown:
			sm.transition_to("Hurt", {"duration": skill.stun})
		else:
			sm.receive_hit(attacker, skill, knockdown)
	return true

static func shake(amount: float) -> void:
	if camera_shake_callback.is_valid():
		camera_shake_callback.call(amount)

static func _play_hit_sound(target: Actor25D, skill: SkillData, kb: Vector3, died: bool) -> void:
	if target.team == Actor25D.Team.PLAYER:
		AudioManager.sfx("player_down" if died else "player_hurt")
		return
	var heavy: bool = skill.causes_knockdown or kb.z > 0.0 or skill.kind != SkillData.Kind.NORMAL
	if target.has_armor() and not died:
		AudioManager.sfx("hit_armor", -7.0)
	AudioManager.sfx("hit_heavy" if heavy or died else "hit")
