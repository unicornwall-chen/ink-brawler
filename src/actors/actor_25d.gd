class_name Actor25D
extends CharacterBody2D
## 2.5D 實體基底。根節點只在地面（X/Y）移動，跳躍／浮空高度由 z_height 表示，
## 透過 VisualPivot.position.y = -z_height 呈現；Shadow 隨高度縮小變淡。

signal landed(impact_speed: float)
signal damaged(amount: float, skill: SkillData, attacker: Actor25D)
signal died(actor: Actor25D)
signal poise_broken(actor: Actor25D)
signal hitstop_started(duration: float)
signal hitstop_ended()

enum Team { PLAYER, ENEMY }

@export var team: Team = Team.ENEMY
@export var max_hp: float = 100.0
@export var max_poise: float = 30.0
@export var body_height: float = 96.0
@export var walk_speed: float = 220.0
@export var run_speed: float = 400.0
@export var jump_speed: float = 620.0
@export var gravity_z: float = 1800.0
@export var ground_friction: float = 1400.0
@export var bounce_ratio: float = 0.35
@export var bounce_min_speed: float = 420.0
@export var max_qi: float = 100.0

var hp: float = 100.0
var poise: float = 30.0
var qi: float = 0.0                 # 氣力：放絕技用
var _slide: Vector2 = Vector2.ZERO  # 雨天地滑用的實際速度
var _wade_dist: float = 0.0
var ult: float = 0.0                # 墨意：0～100，滿了才能放奧義，不會被絕技用掉
var z_height: float = 0.0
var z_velocity: float = 0.0
var facing: int = 1
var is_running: bool = false
var airborne_from_hit: bool = false
## 無敵可能同時來自多個原因（起身、奧義、接關、符咒），各自開關才不會互相取消。
var _invuln: Dictionary = {}
var invulnerable: bool:
	get:
		return not _invuln.is_empty()
var super_armor: bool = false
var temp_armor: bool = false        # 出招期間的霸體
var poise_just_broke: bool = false
var body_radius: float = 26.0       # 地面上佔的半徑，用來算有沒有被範圍掃到
var view_scale: float = 1.0         # 角色圖的基本放大倍率（遠近縮放另外乘）
var scripted_motion: bool = false   # 撲擊、衝鋒等由招式直接控制位置
var gravity_mult: float = 1.0
var slow_mult: float = 1.0
var _slow_left: float = 0.0
var _frozen_left: float = 0.0
var _pull_target: Vector2 = Vector2.ZERO
var _pull_left: float = 0.0
var alive: bool = true
var damage_scale: float = 1.0
var speed_mult: float = 1.0
var _haste_left: float = 0.0
var sprite_kind: String = ""

## 局部頓幀：只凍結本角色的動畫、位移與狀態計時，不動 Engine.time_scale。
var hitstop_left: float = 0.0
var frozen_by_item: bool = false

var ground_velocity: Vector2 = Vector2.ZERO  # 擊退等外部速度
var move_input: Vector2 = Vector2.ZERO

@onready var shadow: Sprite2D = get_node_or_null("Shadow")
@onready var visual_pivot: Node2D = get_node_or_null("VisualPivot")
@onready var combat_pivot: Node2D = get_node_or_null("CombatPivot")
@onready var animation_player: AnimationPlayer = get_node_or_null("VisualPivot/AnimationPlayer")
@onready var state_machine: StateMachine = get_node_or_null("StateMachine")
@onready var hurtbox: HurtboxComponent = get_node_or_null("CombatPivot/Hurtbox")

var _shadow_base_scale: Vector2 = Vector2.ONE
var _shadow_base_alpha: float = 0.45


func _ready() -> void:
	hp = max_hp
	poise = max_poise
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	if shadow:
		_shadow_base_scale = shadow.scale
		_shadow_base_alpha = shadow.modulate.a
	if hurtbox:
		hurtbox.actor = self


## seconds 省略時持續到主動關閉；有給秒數則時間到自動結束。
func set_invuln(source: StringName, on: bool, seconds: float = INF) -> void:
	if on:
		_invuln[source] = seconds
	else:
		_invuln.erase(source)


func start_haste(mult: float, seconds: float) -> void:
	speed_mult = mult
	_haste_left = seconds


func has_armor() -> bool:
	return super_armor or temp_armor


func is_hittable() -> bool:
	return alive and not invulnerable and (hurtbox == null or hurtbox.monitoring)


## 子類別可覆寫：回傳 true 表示這次攻擊被擋下。
func try_block(_attacker: Actor25D, _skill: SkillData, _dir: int) -> bool:
	return false


func slow(mult: float, seconds: float) -> void:
	slow_mult = mult
	_slow_left = maxf(_slow_left, seconds)


func freeze(seconds: float) -> void:
	frozen_by_item = true
	_frozen_left = maxf(_frozen_left, seconds)


## 被長鞭等招式拉到指定位置。
func pull_to(pos: Vector2, seconds: float = 0.2) -> void:
	_pull_target = pos
	_pull_left = seconds
	ground_velocity = Vector2.ZERO


func _tick_timers(delta: float) -> void:
	if _slow_left > 0.0:
		_slow_left -= delta
		if _slow_left <= 0.0:
			slow_mult = 1.0
	if _frozen_left > 0.0:
		_frozen_left -= delta
		if _frozen_left <= 0.0:
			frozen_by_item = false
	for k in _invuln.keys():
		_invuln[k] = float(_invuln[k]) - delta
		if float(_invuln[k]) <= 0.0:
			_invuln.erase(k)
	if _haste_left > 0.0:
		_haste_left -= delta
		if _haste_left <= 0.0:
			speed_mult = 1.0


func is_frozen() -> bool:
	return hitstop_left > 0.0 or frozen_by_item


func is_on_ground() -> bool:
	return z_height <= 0.0


func _physics_process(delta: float) -> void:
	_tick_timers(delta)
	if hitstop_left > 0.0:
		hitstop_left -= delta
		if hitstop_left <= 0.0:
			hitstop_left = 0.0
			_set_anim_paused(false)
			hitstop_ended.emit()
		_update_visuals()
		return
	if frozen_by_item:
		_update_visuals()
		return
	if not scripted_motion:
		_apply_motion(delta)
	if FloorPlane.enabled:
		global_position.y = FloorPlane.clamp_y(global_position.y, 0.0)
	_update_visuals()


func _apply_motion(delta: float) -> void:
	# 地面移動：角色輸入 + 外部擊退
	var speed: float = run_speed if is_running else walk_speed
	if _pull_left > 0.0:
		_pull_left -= delta
		global_position = global_position.lerp(_pull_target, 1.0 - exp(-22.0 * delta))
	var desired: Vector2 = move_input.limit_length(1.0) * speed * speed_mult * slow_mult
	if FloorPlane.enabled:
		desired.y *= FloorPlane.DEPTH_SPEED
	# 不管有沒有推搖桿，擊退速度都要衰減；否則逆著擊退方向走會永遠被往後帶
	var wet: bool = Weather.raining() and is_on_ground()
	ground_velocity = ground_velocity.move_toward(Vector2.ZERO, ground_friction * (Weather.WET_FRICTION if wet and airborne_or_hurt() else 1.0) * delta)
	if wet:
		var in_water: bool = not Weather.puddle_at(global_position).is_empty()
		if in_water:
			desired *= Weather.PUDDLE_SPEED
			_wade(desired.length() * delta)
		# 地滑：速度慢慢追上想走的方向，停下來時會多滑一段
		_slide = _slide.move_toward(desired, Weather.SLIDE_ACCEL * (2.0 if in_water else 1.0) * delta)
		desired = _slide
	else:
		_slide = desired
	velocity = desired + ground_velocity
	move_and_slide()

	# Z 軸重力
	if z_height > 0.0 or z_velocity > 0.0:
		z_velocity -= gravity_z * gravity_mult * delta
		z_height += z_velocity * delta
		if z_height <= 0.0:
			var impact: float = -z_velocity
			z_height = 0.0
			if airborne_from_hit and impact >= bounce_min_speed:
				z_velocity = impact * bounce_ratio
				airborne_from_hit = true
			else:
				z_velocity = 0.0
				airborne_from_hit = false
			landed.emit(impact)


func airborne_or_hurt() -> bool:
	return state_machine != null and state_machine.current_name() in ["Hurt", "Knockdown"]

## 涉水：每走一段距離濺一次水花。
func _wade(dist: float) -> void:
	_wade_dist += dist
	if _wade_dist < 85.0:
		return
	_wade_dist = 0.0
	Weather.current.add_ring(global_position, 2.6)
	Fx.burst(Fx.parent_of(self), "drop", global_position, 12.0, 5, Color(0.75, 0.80, 0.86, 0.85), 260.0, 0.32, 0.10)
	AudioManager.sfx("splash", -5.0 if self is Player25D else -12.0)

func _update_visuals() -> void:
	if visual_pivot:
		visual_pivot.position.y = -z_height
	if combat_pivot:
		# 只換方向，保留依體型設定的放大倍率（攻擊框要跟著放大的圖）
		combat_pivot.scale.x = absf(combat_pivot.scale.x) * float(facing)
	if shadow:
		var t: float = clampf(z_height / 300.0, 0.0, 1.0)
		shadow.scale = _shadow_base_scale * view_scale * FloorPlane.view_scale(global_position.y) * lerpf(1.0, 0.45, t)
		shadow.modulate.a = lerpf(_shadow_base_alpha, 0.1, t)


func set_facing(dir: int) -> void:
	if dir != 0:
		facing = 1 if dir > 0 else -1


func jump(speed: float = -1.0) -> void:
	if is_on_ground():
		z_velocity = jump_speed if speed < 0.0 else speed


func apply_knockback(kb: Vector3, from_facing: int) -> void:
	ground_velocity = Vector2(kb.x * float(from_facing), kb.y)
	if kb.z > 0.0:
		z_velocity = kb.z
		airborne_from_hit = true


## 局部頓幀入口。
func apply_hitstop(ms: int) -> void:
	if ms <= 0:
		return
	var d: float = float(ms) / 1000.0
	if d > hitstop_left:
		hitstop_left = d
	_set_anim_paused(true)
	hitstop_started.emit(d)


func _set_anim_paused(paused: bool) -> void:
	if animation_player:
		animation_player.speed_scale = 0.0 if paused else 1.0


func play_anim(name: String) -> void:
	if animation_player and animation_player.has_animation(name):
		animation_player.play(name)


## 回傳 true 表示這次傷害讓角色死亡。
func take_hit(amount: float, poise_damage: float, skill: SkillData, attacker: Actor25D) -> bool:
	if not alive or invulnerable:
		return false
	hp = maxf(0.0, hp - amount)
	if not has_armor():
		poise -= poise_damage
	damaged.emit(amount, skill, attacker)
	if hp <= 0.0:
		alive = false
		died.emit(self)
		return true
	poise_just_broke = false
	if poise <= 0.0 and not has_armor():
		poise = max_poise
		poise_just_broke = true
		poise_broken.emit(self)
	return false


func heal(amount: float) -> void:
	hp = minf(max_hp, hp + amount)


func add_qi(amount: float) -> void:
	qi = clampf(qi + amount, 0.0, max_qi)

func add_ult(amount: float) -> void:
	ult = clampf(ult + amount, 0.0, 100.0)
