class_name Fx
extends RefCounted
## 水墨特效集中管理。所有特效都是場上的節點，用地面 y 參與前後遮擋。

static var _tex: Dictionary = {}

## 特效貼圖，第一次用到才載入。
static func tx(name: String) -> Texture2D:
	if not _tex.has(name):
		_tex[name] = load("res://assets/fx/%s.png" % name)
	return _tex[name]

## 進關前先全部載入，避免第一次放大招時卡頓。
static func warm() -> void:
	for n in ["array", "arrow", "bell", "puddle1", "puddle2", "puddle3", "crescent", "crescent_thin", "crescent_full", "drop", "fan", "feather", "glow", "petal", "ring", "rock", "splat1", "splat2", "splat3", "stroke", "sword", "talisman", "tornado", "wave"]:
		tx(n)

const INK: Color = Color(0.09, 0.09, 0.12)
const HERO_COLOR: Dictionary = {
	"qinglan": Color(0.45, 0.80, 0.92), "tiebi": Color(0.16, 0.13, 0.11), "yanzi": Color(0.42, 0.55, 0.95),
	"hongxiu": Color(0.86, 0.14, 0.16), "xuanji": Color(1.0, 0.82, 0.30), "moying": Color(0.52, 0.34, 0.82),
}

static var stage: Node2D = null       # 目前關卡；特效都加在這裡

static func parent_of(a: Node) -> Node:
	return stage if stage and is_instance_valid(stage) else a.get_parent()

## 單張圖特效。o：h 離地高度、color、scale(Vector2)、rot、life、grow、flip、add 發光、spin、vel、fade_in
static func sprite(parent: Node, tex: String, pos: Vector2, o: Dictionary = {}) -> FxSprite:
	var f := FxSprite.new()
	f.tex = tx(tex)
	f.position = pos
	f.h = float(o.get("h", 0.0))
	f.tint = o.get("color", Color.WHITE)
	f.sc = o.get("scale", Vector2.ONE)
	f.rot = float(o.get("rot", 0.0))
	f.life = float(o.get("life", 0.3))
	f.grow = float(o.get("grow", 0.0))
	f.flip = int(o.get("flip", 1))
	f.spin = float(o.get("spin", 0.0))
	f.vel = o.get("vel", Vector2.ZERO)
	f.vel_h = float(o.get("vel_h", 0.0))
	f.hold = float(o.get("hold", 0.0))
	f.y_bias = float(o.get("bias", 4.0))
	if bool(o.get("add", false)):
		f.material = _add_mat()
	if bool(o.get("floor", false)):
		f.z_index = -5
	parent.add_child(f)
	return f

static var _add: CanvasItemMaterial
static func _add_mat() -> CanvasItemMaterial:
	if _add == null:
		_add = CanvasItemMaterial.new()
		_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _add

## 弧形刀光：先一層濃墨，再一層角色顏色。
static func slash(a: Actor25D, reach: float, color: Color, o: Dictionary = {}) -> void:
	var p: Node = parent_of(a)
	var k: float = reach / 230.0
	var sy: float = float(o.get("flat", 0.55))
	var h: float = a.z_height + float(o.get("h", 92.0)) * a.view_scale / 1.55
	var pos: Vector2 = a.global_position + Vector2(float(o.get("fwd", 0.12)) * reach * float(a.facing), 0.0)
	var tex: String = String(o.get("tex", "crescent"))
	var rot: float = float(o.get("rot", 0.0)) * float(a.facing)
	var life: float = float(o.get("life", 0.22))
	var up: float = -1.0 if bool(o.get("invert", false)) else 1.0
	sprite(p, tex, pos, {"h": h, "color": Color(INK, 0.92), "scale": Vector2(k, k * sy * up) * 1.05, "rot": rot, "life": life + 0.05, "flip": a.facing, "grow": 0.18, "bias": 6.0})
	sprite(p, tex, pos, {"h": h, "color": Color(color, 0.95), "scale": Vector2(k, k * sy * up) * 0.93, "rot": rot, "life": life, "flip": a.facing, "grow": 0.22, "bias": 7.0})

static func thrust(a: Actor25D, reach: float, color: Color, h: float = 92.0) -> void:
	var p: Node = parent_of(a)
	var pos: Vector2 = a.global_position + Vector2(reach * 0.62 * float(a.facing), 0.0)
	var hh: float = a.z_height + h * a.view_scale / 1.55
	sprite(p, "stroke", pos, {"h": hh, "color": Color(INK, 0.85), "scale": Vector2(reach / 900.0, 0.30), "life": 0.2, "flip": -a.facing, "grow": 0.1})
	sprite(p, "stroke", pos, {"h": hh, "color": Color(color, 0.95), "scale": Vector2(reach / 960.0, 0.16), "life": 0.17, "flip": -a.facing, "grow": 0.15, "bias": 6.0})

## 地面衝擊環（壓扁成俯視橢圓）。
static func ground_ring(parent: Node, pos: Vector2, radius: float, color: Color, life: float = 0.4) -> void:
	var k: float = radius / 230.0
	sprite(parent, "ring", pos, {"color": color, "scale": Vector2(k, k * SkillData.GROUND_SQUASH) * 0.55, "life": life, "grow": 1.0, "floor": true})

static func splat(parent: Node, pos: Vector2, h: float, color: Color, k: float = 0.6, life: float = 0.4) -> void:
	sprite(parent, "splat%d" % (randi() % 3 + 1), pos, {"h": h, "color": color, "scale": Vector2(k, k), "rot": randf() * TAU, "life": life, "grow": 0.35, "bias": 8.0})

static func hit_spark(t: Actor25D, s: SkillData, dir: int) -> void:
	var p: Node = parent_of(t)
	var h: float = t.z_height + 85.0 * t.view_scale / 1.55
	var big: bool = s.causes_knockdown or s.kind != SkillData.Kind.NORMAL
	splat(p, t.global_position + Vector2(8.0 * float(dir), 0.0), h, Color(INK, 0.9), 0.62 if big else 0.42, 0.3)
	var c: Color = s.fx.get("color", Color(1.0, 0.95, 0.85))
	sprite(p, "glow", t.global_position, {"h": h, "color": c, "scale": Vector2(1.6, 1.6) * (1.3 if big else 0.9), "life": 0.13, "add": true, "bias": 9.0})

static func bolt(parent: Node, pos: Vector2, color: Color = Color(1.0, 0.9, 0.45), width: float = 9.0) -> void:
	var b := FxBolt.new()
	b.position = pos
	b.color = color
	b.width = width
	parent.add_child(b)

static func whip(a: Actor25D, reach: float, back: float, circle: bool = false, life: float = 0.26) -> void:
	var w := FxWhip.new()
	w.actor = a
	w.reach = reach
	w.back = back
	w.circle = circle
	w.life = life
	w.facing = a.facing
	parent_of(a).add_child(w)

## 殘影：複製角色目前這一格。
static func ghost(a: Actor25D, color: Color, life: float = 0.28) -> void:
	var body: Sprite2D = a.get_node_or_null("VisualPivot/Body") as Sprite2D
	if body == null or body.texture == null:
		return
	var f := FxSprite.new()
	f.tex = body.texture
	f.position = a.global_position
	f.h = a.z_height + 0.5 * body.texture.get_height() * body.scale.y
	f.sc = body.scale
	f.flip = -1 if body.flip_h else 1
	f.tint = color
	f.life = life
	f.y_bias = -2.0
	parent_of(a).add_child(f)

static func label(parent: Node, pos: Vector2, h: float, text: String, color: Color = Color(0.98, 0.93, 0.80), size: int = 40) -> void:
	var l := FxLabel.new()
	l.position = pos
	l.h = h
	l.text = text
	l.color = color
	l.size = size
	parent.add_child(l)

static func burst(parent: Node, tex: String, pos: Vector2, h: float, n: int, color: Color, speed: float = 420.0, life: float = 0.6, k: float = 0.6) -> void:
	for i in n:
		var a: float = TAU * float(i) / float(n) + randf_range(-0.2, 0.2)
		var v: float = speed * randf_range(0.6, 1.1)
		sprite(parent, tex, pos, {"h": h, "color": color, "scale": Vector2(k, k), "rot": a, "life": life * randf_range(0.8, 1.2), "vel": Vector2(cos(a) * v, sin(a) * v * 0.35), "vel_h": randf_range(20.0, 160.0), "spin": randf_range(-5.0, 5.0)})
