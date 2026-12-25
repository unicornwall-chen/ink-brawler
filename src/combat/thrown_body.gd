class_name ThrownBody
extends Node
## 被丟出去的敵人會撞倒路上的其他敵人。

var body: Actor25D
var thrower: Actor25D
var skill: SkillData
var _t: float = 0.0
var _hit: Dictionary = {}

static func attach(target: Actor25D, by: Actor25D, s: SkillData) -> void:
	var n := ThrownBody.new()
	n.body = target
	n.thrower = by
	n.skill = SkillData.make({"skill_name": "撞擊", "base_damage": s.base_damage * 0.8, "radius": 78.0, "radial": true, "z_reach": 220.0, "knockback": Vector3(260, 0, 260), "hitstop_ms": 50, "poise_damage": 20.0, "causes_knockdown": true})
	target.add_child(n)

func _physics_process(delta: float) -> void:
	_t += delta
	if _t > 0.7 or not is_instance_valid(thrower) or not is_instance_valid(body):
		queue_free()
		return
	for e in CombatArea.targets(get_tree(), thrower.team, body.global_position, 1, body.z_height, skill):
		if e == body or _hit.has(e):
			continue
		_hit[e] = true
		CombatResolver.resolve_hit(thrower, e, skill, 1 if e.global_position.x >= body.global_position.x else -1, -1.0, false)
