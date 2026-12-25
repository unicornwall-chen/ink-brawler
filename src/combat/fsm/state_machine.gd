class_name StateMachine
extends Node
## 節點式有限狀態機：每個子節點是一個 State。

signal state_changed(from: String, to: String)

@export var actor_path: NodePath = NodePath("../")
@export var initial_state: String = "Idle"

var actor: Actor25D
var current: State
var states: Dictionary = {}
var buffer: InputBuffer = InputBuffer.new()
var combo_chain: Array[SkillData] = []   # 普攻各段，由 HeroKit 依角色設定
var grab_data: SkillData
var air_data: SkillData
var cancel_window_open: bool = false
var combo_queued: bool = false
var hitstun: float = 0.0

const BUFFERED_ACTIONS: Array[StringName] = [&"attack", &"jump", &"skill", &"ultimate", &"item"]

func _ready() -> void:
	actor = get_node(actor_path) as Actor25D
	for c in get_children():
		if c is State:
			states[c.name] = c
			(c as State).actor = actor
			(c as State).fsm = self
	if actor:
		actor.state_machine = self
	call_deferred("transition_to", initial_state)

func transition_to(name: String, msg: Dictionary = {}) -> void:
	if not states.has(name):
		push_warning("StateMachine: 沒有狀態 " + name)
		return
	var from: String = current.name if current else ""
	if current:
		current.exit()
	current = states[name]
	cancel_window_open = false
	current.enter(msg)
	state_changed.emit(from, name)

func current_name() -> String:
	return current.name if current else ""

## 由輸入來源（玩家、觸控、AI、網路）呼叫。
func input_action(action: StringName) -> void:
	if action in BUFFERED_ACTIONS:
		buffer.push(action)
	if current and not actor.is_frozen():
		if current.handle_action(action):
			buffer.consume(action)

func _physics_process(delta: float) -> void:
	if current == null or actor == null:
		return
	if actor.is_frozen():
		return
	# 緩衝中的指令交給目前狀態嘗試
	for a in BUFFERED_ACTIONS:
		if buffer.has(a) and current and current.handle_action(a):
			buffer.consume(a)
	if current:
		current.physics_update(delta)

# ---- 動畫 Call Method Track 入口（掛在 AnimationPlayer 的方法軌）----
func open_cancel_window() -> void:
	cancel_window_open = true

func close_cancel_window() -> void:
	cancel_window_open = false

func enable_hitbox(skill_data: SkillData) -> void:
	var hb: HitboxComponent = _hitbox()
	if hb:
		hb.enable_hitbox(skill_data)

func disable_hitbox() -> void:
	var hb: HitboxComponent = _hitbox()
	if hb:
		hb.disable_hitbox()

func on_attack_finished() -> void:
	if current and current.has_method("on_attack_finished"):
		current.call("on_attack_finished")

func _hitbox() -> HitboxComponent:
	if actor and actor.combat_pivot:
		return actor.combat_pivot.get_node_or_null("Hitbox") as HitboxComponent
	return null

# ---- 受擊 ----
func receive_hit(_attacker: Actor25D, skill: SkillData, knockdown: bool) -> void:
	if not actor.alive:
		transition_to("Knockdown", {"dead": true})
		return
	if knockdown:
		transition_to("Knockdown")
	else:
		transition_to("Hurt", {"duration": 0.25 + float(skill.hitstop_ms) / 1000.0})

## 取消後搖：跳躍、奔跑、絕技、絕招。
func try_cancel(action: StringName) -> bool:
	if not cancel_window_open:
		return false
	match action:
		&"jump":
			transition_to("Jump")
			return true
		&"skill":
			return try_skill()
		&"ultimate":
			return try_ultimate()
	return false

func try_skill() -> bool:
	var p: Player25D = actor as Player25D
	if p == null:
		return false
	if actor.qi < HeroKit.skill_cost(p.hero_id):
		p.charge_denied.emit(&"skill")
		return false
	transition_to("Skill")
	return true

func try_ultimate() -> bool:
	if not (actor is Player25D):
		return false
	if actor.ult < 100.0:
		(actor as Player25D).charge_denied.emit(&"ultimate")
		return false
	transition_to("Ultimate")
	return true
