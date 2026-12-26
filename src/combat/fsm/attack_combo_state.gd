class_name AttackComboState
extends State
## 普攻連擊：段數與每段的時間、範圍都來自 HeroKit 招式表。
## 出招前半會自動往同一條縱深靠攏，手機操作也容易打中。

var index: int = 0
var current_skill: SkillData
var _elapsed: float = 0.0
var _dash: float = 0.0
var _fired: bool = false
var _closed: bool = false
var _aim: Actor25D

func enter(msg: Dictionary = {}) -> void:
	index = int(msg.get("index", 0))
	_dash = 420.0 if bool(msg.get("dash", false)) else 0.0
	actor.move_input = Vector2.ZERO
	_start_step()

func _start_step() -> void:
	if index >= fsm.combo_chain.size():
		fsm.transition_to("Idle")
		return
	current_skill = fsm.combo_chain[index]
	if actor is Player25D:
		(actor as Player25D).begin_swing()
	fsm.combo_queued = false
	fsm.cancel_window_open = false
	_elapsed = 0.0
	_fired = false
	_closed = false
	var p: Player25D = actor as Player25D
	if p and absf(p.held_direction().x) > 0.3:
		p.set_facing(int(signf(p.held_direction().x)))
	actor.temp_armor = current_skill.armored
	_aim = _find_aim()
	actor.ground_velocity = Vector2((current_skill.step + _dash) * float(actor.facing), 0.0)
	if _aim and absf(_aim.global_position.x - actor.global_position.x) < 70.0 and current_skill.step < 900.0:
		actor.ground_velocity.x *= 0.25      # 已經貼近就不要衝過頭
	_dash = 0.0
	actor.play_anim(current_skill.animation_name)
	if p:
		AudioManager.sfx("swing_" + p.hero_id, 0.0, 1.0 - 0.04 * float(index))
		# 起手喊一聲，最後一段喊收尾
		if index == fsm.combo_chain.size() - 1:
			AudioManager.voice(p, p.hero_id + "_fin", 0.6, true)
		else:
			AudioManager.voice(p, p.hero_id + "_atk", 0.7)

func _find_aim() -> Actor25D:
	var best: Actor25D = null
	var best_d: float = INF
	var range_x: float = maxf(current_skill.reach, current_skill.radius + current_skill.offset) + 110.0
	if not current_skill.projectile.is_empty():
		range_x = 640.0
	for n in actor.get_tree().get_nodes_in_group("enemies"):
		var e: Actor25D = n as Actor25D
		if e == null or not e.is_hittable():
			continue
		var dx: float = (e.global_position.x - actor.global_position.x) * float(actor.facing)
		var dy: float = absf(e.global_position.y - actor.global_position.y)
		if dx < -30.0 or dx > range_x or dy > 130.0:
			continue
		var d: float = dx + dy * 2.0
		if d < best_d:
			best_d = d
			best = e
	return best

func physics_update(delta: float) -> void:
	_elapsed += delta
	var s: SkillData = current_skill
	if not _fired:
		if _aim and is_instance_valid(_aim) and _aim.alive:
			var dy: float = _aim.global_position.y - actor.global_position.y
			actor.ground_velocity.y = clampf(dy * 9.0, -340.0, 340.0) if absf(dy) > 10.0 else 0.0
		if _elapsed >= s.hit_start:
			_fired = true
			actor.ground_velocity.y = 0.0
			fsm.enable_hitbox(s)
			for o in s.projectile.get("list", []):
				InkProjectile.spawn(actor, s, o)
			HeroKit.play_fx(actor, s)
			if s.shake > 0.0:
				CombatResolver.shake(s.shake * 0.5)
	elif not _closed and _elapsed >= s.hit_end:
		_closed = true
		fsm.disable_hitbox()
		actor.temp_armor = false
	if _elapsed >= s.cancel_at:
		fsm.open_cancel_window()
		if fsm.combo_queued and index + 1 < fsm.combo_chain.size():
			index += 1
			fsm.disable_hitbox()
			_start_step()
			return
	if _elapsed >= s.total:
		on_attack_finished()

func handle_action(action: StringName) -> bool:
	if action == &"attack":
		if index + 1 < fsm.combo_chain.size():
			fsm.combo_queued = true
			return true
		return false
	return fsm.try_cancel(action)

func on_attack_finished() -> void:
	fsm.disable_hitbox()
	if fsm.combo_queued and index + 1 < fsm.combo_chain.size():
		index += 1
		_start_step()
		return
	fsm.transition_to("Idle")

func exit() -> void:
	if actor is Player25D:
		(actor as Player25D).end_swing()
	fsm.disable_hitbox()
	actor.temp_armor = false
