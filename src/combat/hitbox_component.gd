class_name HitboxComponent
extends Area2D
## 攻擊框：enable_hitbox(招式) 期間，每個物理影格用 CombatArea 檢查地面範圍。
## 同一次攻擊每個目標只中一次；招式 hits > 1 時依 hit_gap 重複結算。

signal hit_landed(target: Actor25D, skill: SkillData)

@export var owner_path: NodePath
var owner_actor: Actor25D
var skill: SkillData
var active: bool = false
var _already_hit: Array[Actor25D] = []
var _hits_left: int = 0
var _gap_t: float = 0.0

func _ready() -> void:
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	if owner_path != NodePath():
		owner_actor = get_node_or_null(owner_path) as Actor25D
	else:
		var n: Node = get_parent()
		while n and not (n is Actor25D):
			n = n.get_parent()
		owner_actor = n as Actor25D

func enable_hitbox(skill_data: SkillData) -> void:
	skill = skill_data
	active = true
	_already_hit.clear()
	_hits_left = maxi(1, skill.hits) - 1
	_gap_t = 0.0
	_hit_breakables()

func disable_hitbox() -> void:
	active = false

func _physics_process(delta: float) -> void:
	if not active or owner_actor == null or skill == null or owner_actor.is_frozen():
		return
	if _hits_left > 0:
		_gap_t += delta
		if _gap_t >= skill.hit_gap:
			_gap_t = 0.0
			_hits_left -= 1
			_already_hit.clear()
	var a: Actor25D = owner_actor
	for t in CombatArea.targets(get_tree(), a.team, a.global_position, a.facing, a.z_height, skill):
		if t in _already_hit:
			continue
		_already_hit.append(t)
		var dir: int = a.facing
		if skill.radial or skill.back > 60.0:
			dir = 1 if t.global_position.x >= a.global_position.x else -1
		if CombatResolver.resolve_hit(a, t, skill, dir):
			hit_landed.emit(t, skill)

func _hit_breakables() -> void:
	if owner_actor == null or owner_actor.team != Actor25D.Team.PLAYER:
		return
	Breakable.break_in_area(owner_actor, owner_actor.global_position, owner_actor.facing, skill)
