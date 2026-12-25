class_name InkProjectile
extends Node2D
## 投射物：在地面座標移動，碰到同一塊地面上的敵方就命中。可穿透、追蹤、被墨傘反彈。

var owner_actor: Actor25D
var team: Actor25D.Team = Actor25D.Team.ENEMY
var dmg_scale: float = 1.0
var skill: SkillData
var velocity: Vector2 = Vector2.ZERO
var h: float = 90.0
var life: float = 1.2
var pierce: bool = false
var homing: float = 0.0          # 縱深方向最多修正多少（px/秒）
var kind: String = "arrow"
var tint: Color = Color.WHITE
var size: float = 1.0
var rehit: float = 0.0           # 大於 0：穿透物每隔幾秒可再打同一目標（沙捲）
var _hit: Dictionary = {}
var _t: float = 0.0

static func spawn(a: Actor25D, s: SkillData, o: Dictionary) -> InkProjectile:
	var p := InkProjectile.new()
	p.owner_actor = a
	p.team = a.team
	p.dmg_scale = a.damage_scale
	p.skill = s
	p.kind = String(o.get("kind", "arrow"))
	var f: float = float(a.facing)
	p.velocity = Vector2(float(o.get("speed", 800.0)) * f, float(o.get("vy", 0.0)))
	if p.kind == "arrow" and Weather.raining():
		p.velocity.x *= Weather.ARROW_SPEED      # 雨水打濕箭羽
	p.h = a.z_height + float(o.get("h", 92.0)) * a.view_scale / 1.55
	p.life = float(o.get("life", 1.1))
	p.pierce = bool(o.get("pierce", false))
	p.homing = float(o.get("homing", 0.0))
	p.tint = o.get("color", Color.WHITE)
	p.size = float(o.get("size", 1.0))
	p.rehit = float(o.get("rehit", 0.0))
	p.position = a.global_position + Vector2(float(o.get("x", 46.0)) * f, float(o.get("y", 0.0)))
	Fx.parent_of(a).add_child(p)
	p.add_to_group("projectiles")
	return p

func _physics_process(delta: float) -> void:
	_t += delta
	if _t >= life:
		_expire()
		return
	if homing > 0.0:
		var best: Actor25D = null
		for n in get_tree().get_nodes_in_group("actors"):
			var t: Actor25D = n as Actor25D
			if t and t.team != team and t.is_hittable() and (t.global_position.x - global_position.x) * signf(velocity.x) > -20.0:
				if best == null or t.global_position.distance_to(global_position) < best.global_position.distance_to(global_position):
					best = t
		if best:
			velocity.y = move_toward(velocity.y, clampf((best.global_position.y - global_position.y) * 5.0, -homing, homing), 1400.0 * delta)
	position += velocity * delta
	var y0: float = position.y
	position.y = clampf(position.y, FloorPlane.TOP - 6.0, FloorPlane.BOTTOM + 6.0) if FloorPlane.enabled else position.y
	if position.y != y0:
		velocity.y = -velocity.y if kind == "tornado" else 0.0
	for t in CombatArea.targets(get_tree(), team, global_position, 1 if velocity.x >= 0.0 else -1, maxf(0.0, h - 92.0), skill):
		var id: int = t.get_instance_id()
		if _hit.has(id) and (rehit <= 0.0 or _t - float(_hit[id]) < rehit):
			continue
		_hit[id] = _t
		var from: Actor25D = owner_actor if is_instance_valid(owner_actor) else null
		var before: Actor25D.Team = team
		CombatResolver.resolve_hit(from, t, skill, 1 if velocity.x >= 0.0 else -1, dmg_scale, false)
		if team != before:
			return   # 被反彈了，換邊繼續飛
		if not pierce:
			_expire()
			return
	queue_redraw()

func reflect(new_owner: Actor25D) -> void:
	owner_actor = new_owner
	team = new_owner.team
	dmg_scale = new_owner.damage_scale * 1.6
	velocity = Vector2(-velocity.x * 1.25, 0.0)
	_hit.clear()
	_t = 0.0

func _expire() -> void:
	if kind in ["talisman", "wave", "fan", "palm"]:
		Fx.splat(get_parent(), global_position, h, Color(tint if kind != "talisman" else Color(1, 0.8, 0.3), 0.8), 0.34, 0.25)
	queue_free()

func _draw() -> void:
	var f: float = signf(velocity.x) if velocity.x != 0.0 else 1.0
	# 地面影子讓玩家看得出它在哪一條縱深
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.36))
	draw_circle(Vector2.ZERO, 26.0 * size, Color(0, 0, 0, 0.28))
	var ang: float = atan2(velocity.y * 0.5, absf(velocity.x)) * f
	match kind:
		"arrow":
			draw_set_transform(Vector2(0, -h), ang, Vector2(0.62 * f, 0.8) * size)
			draw_texture(Fx.tx("arrow"), Vector2(-150, -20), Color(0.08, 0.08, 0.10))
		"talisman":
			draw_set_transform(Vector2(0, -h), ang, Vector2(0.62 * f, 0.62 * cos(_t * 16.0)) * size)
			draw_texture_rect(Fx.tx("talisman"), Rect2(-64, -28, 128, 56), false, Color(1, 1, 1), true)
			draw_set_transform(Vector2(0, -h), 0.0, Vector2.ONE * size)
			draw_texture(Fx.tx("glow"), Vector2(-64, -64), Color(1.0, 0.75, 0.25, 0.45))
		"wave", "palm":
			for i in 3:
				draw_set_transform(Vector2(-float(i) * 26.0 * f, -h), 0.0, Vector2(0.62 * f, 0.62) * size * (1.0 - 0.1 * float(i)))
				draw_texture(Fx.tx("wave"), Vector2(-120, -160), Color(Fx.INK if i == 1 else tint, 0.92 - 0.3 * float(i)))
		"fan":
			draw_set_transform(Vector2(0, -h), _t * 18.0 * f, Vector2(0.55, 0.55) * size)
			draw_texture(Fx.tx("fan"), Vector2(-120, -130), Color.WHITE)
		"rock":
			draw_set_transform(Vector2(0, -h), _t * 7.0 * f, Vector2(0.75, 0.75) * size)
			draw_texture(Fx.tx("rock"), Vector2(-64, -64), Color.WHITE)
		"tornado":
			for i in 2:
				draw_set_transform(Vector2(sin(_t * 7.0 + float(i)) * 10.0, 0.0), 0.0, Vector2((0.95 + 0.08 * sin(_t * 11.0)) * (1.0 if i == 0 else -0.8), 0.9) * size)
				draw_texture(Fx.tx("tornado"), Vector2(-120, -346), Color(tint, 0.75 if i == 0 else 0.45))
		_:
			draw_set_transform(Vector2(0, -h), _t * 9.0, Vector2.ONE * size * 0.4)
			draw_texture(Fx.tx("splat1"), Vector2(-128, -128), Color(tint, 0.95))
