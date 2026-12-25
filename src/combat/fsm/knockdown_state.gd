class_name KnockdownState
extends State
## 倒地。玩家 HP 歸零時交給 ContinueSystem 處理接關；敵人倒地後消失。

var _t: float = 0.0
var dead: bool = false
const LIE_TIME: float = 0.9

func enter(msg: Dictionary = {}) -> void:
	_t = 0.0
	dead = bool(msg.get("dead", false)) or not actor.alive
	actor.move_input = Vector2.ZERO
	actor.play_anim("knockdown")
	fsm.disable_hitbox()
	if actor.hurtbox and dead:
		actor.hurtbox.set_deferred("monitoring", false)
	if dead and actor.team == Actor25D.Team.PLAYER and ContinueSystem:
		ContinueSystem.on_player_down(actor)

func physics_update(delta: float) -> void:
	_t += delta
	if not actor.is_on_ground():
		return
	if dead:
		return   # 敵人的淡出與移除由 Enemy25D._on_died 處理
	if _t >= LIE_TIME:
		fsm.transition_to("WakeUp")
