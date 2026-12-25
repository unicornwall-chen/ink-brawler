class_name ZoneAttack
extends Node2D
## 地面預警區：先在地上畫出範圍並逐漸填滿，時間到才判定。敵人的大範圍招式都有預警。

var owner_actor: Actor25D
var team: Actor25D.Team = Actor25D.Team.ENEMY
var dmg_scale: float = 1.0
var skill: SkillData
var delay: float = 0.9
var style: String = "ink"
var facing: int = 1
var color: Color = Color(0.80, 0.10, 0.08)
var follow: Actor25D               # 預警前半段跟著目標移動
var follow_time: float = 0.0
var mark_only: bool = false        # 只畫預警，不判定（衝鋒路線）
var _t: float = 0.0
var _fired: bool = false

static func spawn(a: Actor25D, pos: Vector2, s: SkillData, wait: float, look: String = "ink") -> ZoneAttack:
	var z := ZoneAttack.new()
	z.owner_actor = a
	z.team = a.team
	z.dmg_scale = a.damage_scale
	z.skill = s
	z.delay = wait
	z.style = look
	z.facing = a.facing
	z.position = Vector2(pos.x, FloorPlane.clamp_y(pos.y, 4.0) if FloorPlane.enabled else pos.y)
	if a.team == Actor25D.Team.PLAYER:
		z.color = Color(0.9, 0.75, 0.35)
	z.z_index = 4 if look in ["bell", "rock"] else -6
	Fx.parent_of(a).add_child(z)
	z.add_to_group("zones")
	return z

func _physics_process(delta: float) -> void:
	_t += delta
	if follow and is_instance_valid(follow) and _t < follow_time:
		position = position.lerp(follow.global_position, 1.0 - exp(-9.0 * delta))
	if not _fired and _t >= delay:
		_fired = true
		if not mark_only:
			_fire()
	if _fired and _t >= delay + 0.12:
		queue_free()
	queue_redraw()

func _fire() -> void:
	var from: Actor25D = owner_actor if is_instance_valid(owner_actor) else null
	var p: Node = get_parent()
	var r: float = skill.radius if skill.shape == SkillData.Shape.ELLIPSE else skill.depth
	match style:
		"thunder":
			Fx.bolt(p, global_position)
			AudioManager.sfx("thunder", -3.0)
		"sword":
			Fx.sprite(p, "sword", global_position, {"h": 120.0, "scale": Vector2(1.1, 1.0), "life": 0.35, "hold": 0.25})
			Fx.ground_ring(p, global_position, r, Color(0.6, 0.9, 1.0, 0.8), 0.35)
			AudioManager.sfx("ice", -5.0)
		"bell":
			Fx.ground_ring(p, global_position, r * 1.15, Color(0.75, 0.6, 0.3, 0.9), 0.5)
			Fx.sprite(p, "bell", global_position, {"h": 150.0, "scale": Vector2(0.95, 0.95), "life": 0.35, "hold": 0.55})
			AudioManager.sfx("gong", -6.0, 1.3)
			CombatResolver.shake(12.0)
		"rock":
			Fx.burst(p, "rock", global_position, 30.0, 6, Color.WHITE, 340.0, 0.5, 0.25)
			Fx.ground_ring(p, global_position, r, Color(0.2, 0.18, 0.16, 0.8), 0.35)
			AudioManager.sfx("quake", -5.0)
		"stroke":
			var w: float = skill.reach + skill.back
			Fx.sprite(p, "stroke", global_position + Vector2((skill.reach - skill.back) * 0.5 * float(facing), 0.0), {"h": 26.0, "color": Color(0.05, 0.04, 0.07, 0.96), "scale": Vector2(w / 1000.0, skill.depth / 52.0), "life": 0.45, "hold": 0.08, "flip": facing})
			AudioManager.sfx("brush", -2.0)
		"rain":
			Fx.sprite(p, "drop", global_position, {"h": 130.0, "color": Color(0.12, 0.08, 0.2, 0.95), "scale": Vector2(0.9, 1.1), "life": 0.16})
			Fx.splat(p, global_position, 8.0, Color(0.10, 0.07, 0.16, 0.9), 0.5, 0.35)
			AudioManager.sfx("ink_die", -9.0, 1.3)
		"slam":
			Fx.ground_ring(p, global_position, r, Color(0.10, 0.09, 0.11, 0.9), 0.4)
			Fx.splat(p, global_position, 20.0, Color(Fx.INK, 0.9), r / 150.0, 0.35)
			AudioManager.sfx("quake", -3.0)
			CombatResolver.shake(10.0)
		_:
			Fx.splat(p, global_position, 34.0, Color(0.09, 0.06, 0.13, 0.95), r / 115.0, 0.45)
			Fx.ground_ring(p, global_position, r, Color(0.25, 0.10, 0.35, 0.8), 0.35)
			AudioManager.sfx("ink_die", -4.0, 0.8)
	var hit_list: Array = CombatArea.targets(get_tree(), team, global_position, facing, 0.0, skill)
	var k: float = dmg_scale * (Weather.thunder_scale() if style == "thunder" else 1.0)
	for t in hit_list:
		var dir: int = 1 if t.global_position.x >= global_position.x else -1
		if skill.shape == SkillData.Shape.BOX and not skill.radial:
			dir = facing
		CombatResolver.resolve_hit(from, t, skill, dir, k, false)
	if style == "thunder" and team == Actor25D.Team.PLAYER:
		Weather.conduct(from, global_position, skill, k, hit_list)

func _draw() -> void:
	if _fired and not mark_only:
		return
	var u: float = clampf(_t / maxf(delay, 0.01), 0.0, 1.0)
	var pulse: float = 0.75 + 0.25 * sin(_t * 18.0)
	var a: float = clampf(_t / 0.12, 0.0, 1.0)
	if skill.shape == SkillData.Shape.ELLIPSE:
		var c: Vector2 = Vector2(skill.offset * float(facing), 0.0)
		draw_set_transform(c, 0.0, Vector2(1.0, SkillData.GROUND_SQUASH))
		draw_circle(Vector2.ZERO, skill.radius, Color(color, 0.16 * a))
		draw_circle(Vector2.ZERO, skill.radius * u, Color(color, 0.28 * a))
		draw_arc(Vector2.ZERO, skill.radius, 0.0, TAU, 48, Color(color, 0.85 * pulse * a), 5.0, true)
	else:
		var x0: float = -skill.back if facing > 0 else -skill.reach
		var w: float = skill.reach + skill.back
		var r := Rect2(x0, -skill.depth, w, skill.depth * 2.0)
		draw_rect(r, Color(color, 0.13 * a))
		if facing > 0:
			draw_rect(Rect2(x0, -skill.depth, w * u, skill.depth * 2.0), Color(color, 0.22 * a))
		else:
			draw_rect(Rect2(x0 + w * (1.0 - u), -skill.depth, w * u, skill.depth * 2.0), Color(color, 0.22 * a))
		for y in [-skill.depth, skill.depth]:
			draw_line(Vector2(x0, y), Vector2(x0 + w, y), Color(color, 0.8 * pulse * a), 4.0, true)
	if style == "bell":
		draw_set_transform(Vector2.ZERO)
		var hh: float = lerpf(900.0, 150.0, u * u * u)
		draw_texture_rect(Fx.tx("bell"), Rect2(-142, -hh - 171, 285, 342), false, Color(1, 1, 1, clampf(u * 2.0, 0.0, 1.0)))
	elif style == "rock":
		draw_set_transform(Vector2.ZERO)
		draw_texture_rect(Fx.tx("rock"), Rect2(-48, -lerpf(1000.0, 30.0, u * u) - 48, 96, 96), false)
