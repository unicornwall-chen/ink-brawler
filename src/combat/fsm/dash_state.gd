class_name DashState
extends State
## 衝刺：往搖桿方向（沒推就往面向）快速滑出一段，途中無敵、可穿過敵人的攻擊。
## 衝刺中按普攻會接前衝斬；衝完還推著搖桿就直接跑起來。

const TIME: float = 0.22
const SPEED: float = 1650.0
const COOLDOWN: float = 0.65

var _t: float = 0.0
var _ghost_t: float = 0.0
var _dir: Vector2 = Vector2.RIGHT

func enter(_msg: Dictionary = {}) -> void:
	var p: Player25D = actor as Player25D
	_t = 0.0
	_ghost_t = 0.0
	_dir = Vector2(float(actor.facing), 0.0)
	if p and p.held_direction().length() > 0.3:
		_dir = p.held_direction().normalized()
		if absf(_dir.x) > 0.3:
			p.set_facing(int(signf(_dir.x)))
	if p:
		p.dash_cooldown = COOLDOWN
	_dir.y *= 0.55           # 縱深方向走得比較短
	actor.move_input = Vector2.ZERO
	actor.set_invuln(&"dash", true, TIME + 0.06)
	actor.play_anim("run")
	AudioManager.sfx("wind", -4.0, 1.35)
	Fx.burst(Fx.parent_of(actor), "splat3", actor.global_position, 14.0, 5, Color(0.10, 0.10, 0.13, 0.7), 260.0, 0.3, 0.12)

func pose() -> String:
	return "run4"

func physics_update(delta: float) -> void:
	_t += delta
	_ghost_t -= delta
	actor.ground_velocity = _dir * SPEED * lerpf(1.0, 0.55, clampf(_t / TIME, 0.0, 1.0))
	if _ghost_t <= 0.0 and actor is Player25D:
		_ghost_t = 0.05
		var c: Color = Fx.HERO_COLOR.get((actor as Player25D).hero_id, Color(0.2, 0.2, 0.25))
		Fx.ghost(actor, Color(c.r, c.g, c.b, 0.5))
	if _t >= TIME:
		fsm.transition_to("Idle")

func handle_action(action: StringName) -> bool:
	match action:
		&"attack":
			if _t < 0.06:
				return false          # 留在緩衝，衝出去之後再出手
			fsm.transition_to("AttackCombo", {"index": 0, "dash": true})
			return true
		&"jump":
			fsm.transition_to("Jump")
			return true
		&"skill":
			return fsm.try_skill()
		&"ultimate":
			return fsm.try_ultimate()
	return false

func exit() -> void:
	actor.ground_velocity = actor.ground_velocity.limit_length(260.0)
