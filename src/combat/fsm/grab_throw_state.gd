class_name GrabThrowState
extends State
## 近身抓取投擲：抓住正前方貼近、同一縱深的敵人，短暫定住後往前丟出並擊倒。

const GRAB_RANGE_X: float = 44.0
const GRAB_RANGE_Y: float = 18.0
const COOLDOWN: float = 1.4

var target: Actor25D
var _t: float = 0.0
var _thrown: bool = false

## 要貼身、而且正推向敵人時按攻擊才會抓，平常連打不會誤觸。
static func find_grab_target(actor: Actor25D) -> Actor25D:
	var p: Player25D = actor as Player25D
	if p == null or p.grab_cooldown > 0.0 or p.held_direction().x * float(p.facing) < 0.3:
		return null
	for n in actor.get_tree().get_nodes_in_group("actors"):
		var other: Actor25D = n as Actor25D
		if other == null or other == actor or other.team == actor.team or not other.alive:
			continue
		if not other.is_on_ground() or other.has_armor() or not other.is_hittable():
			continue
		var dx: float = (other.global_position.x - actor.global_position.x) * float(actor.facing)
		if dx >= 0.0 and dx <= GRAB_RANGE_X and absf(other.global_position.y - actor.global_position.y) <= GRAB_RANGE_Y:
			return other
	return null

func enter(msg: Dictionary = {}) -> void:
	target = msg.get("target") as Actor25D
	_t = 0.0
	_thrown = false
	actor.move_input = Vector2.ZERO
	actor.play_anim("grab")
	if actor is Player25D:
		(actor as Player25D).grab_cooldown = COOLDOWN
	if target == null or not target.alive:
		fsm.transition_to("Idle")
		return
	AudioManager.sfx("grab")
	target.ground_velocity = Vector2.ZERO
	if target.state_machine:
		target.state_machine.transition_to("Hurt", {"duration": 0.8, "held": true})

func physics_update(delta: float) -> void:
	_t += delta
	if target and is_instance_valid(target) and not _thrown:
		target.global_position = actor.global_position + Vector2(62.0 * float(actor.facing), 1.0)
		target.facing = -actor.facing
		if _t >= 0.35:
			_thrown = true
			AudioManager.sfx("throw")
			var skill: SkillData = fsm.grab_data
			if skill and (not NetworkManager or NetworkManager.is_authority()):
				AudioManager.sfx("hit_heavy")
				var died: bool = target.take_hit(skill.damage() * actor.damage_scale, skill.poise_damage, skill, actor)
				target.apply_knockback(skill.knockback, actor.facing)
				ThrownBody.attach(target, actor, skill)
				actor.apply_hitstop(skill.hitstop_ms)
				target.apply_hitstop(skill.hitstop_ms)
				if target.state_machine:
					target.state_machine.transition_to("Knockdown", {"dead": died})
	if _t >= 0.7:
		fsm.transition_to("Idle")

func exit() -> void:
	# 抓到一半被打斷：放開敵人，否則他會一直定住
	if not _thrown and target and is_instance_valid(target) and target.alive and target.state_machine and target.state_machine.current_name() == "Hurt":
		target.state_machine.transition_to("Idle")
	target = null
