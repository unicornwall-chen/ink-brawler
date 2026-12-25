class_name CombatArea
extends RefCounted
## 平面戰場的範圍判定。所有攻擊（普攻、投射物、落雷、衝鋒）都走這裡。

static func in_area(center: Vector2, facing: int, z: float, s: SkillData, t: Actor25D) -> bool:
	if s.screen_wide:
		return true
	if absf(t.z_height - z) > s.z_reach:
		return false
	var dx: float = (t.global_position.x - center.x) * float(facing)
	var dy: float = t.global_position.y - center.y
	var rx: float = t.body_radius
	var ry: float = t.body_radius * 0.4
	if s.shape == SkillData.Shape.ELLIPSE:
		var a: float = s.radius + rx
		var b: float = s.radius * SkillData.GROUND_SQUASH + ry
		var ex: float = (dx - s.offset) / a
		var ey: float = dy / b
		return ex * ex + ey * ey <= 1.0
	return dx >= -s.back - rx and dx <= s.reach + rx and absf(dy) <= s.depth + ry

static func targets(tree: SceneTree, team: Actor25D.Team, center: Vector2, facing: int, z: float, s: SkillData) -> Array[Actor25D]:
	var out: Array[Actor25D] = []
	for n in tree.get_nodes_in_group("actors"):
		var t: Actor25D = n as Actor25D
		if t == null or t.team == team or not t.is_hittable():
			continue
		if in_area(center, facing, z, s, t):
			out.append(t)
	return out

## 對範圍內所有目標結算一次，回傳打中的目標。
static func strike(attacker: Actor25D, center: Vector2, s: SkillData, facing: int = 0, z: float = 0.0, self_stop: bool = false) -> Array[Actor25D]:
	var f: int = facing if facing != 0 else attacker.facing
	var got: Array[Actor25D] = targets(attacker.get_tree(), attacker.team, center, f, z, s)
	for t in got:
		var dir: int = f
		if s.radial:
			dir = 1 if t.global_position.x >= center.x else -1
		CombatResolver.resolve_hit(attacker, t, s, dir, -1.0, self_stop)
	return got
