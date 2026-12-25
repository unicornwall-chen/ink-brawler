class_name Weather
extends Node2D
## 雨天。第 1 關（黑墨雨）與第 3 關（煙雨樓）會下雨，而且會影響戰鬥：
##   地滑：起步、停步、被擊退都會多滑一段，敵我都一樣。
##   積水：踩進去速度變慢並濺起水花，敵我都一樣，可以把敵人引進去。
##   導電：玄機的雷打在積水裡，同一灘水裡的敵人全部一起觸電。
##   結冰：青嵐的霜天在雨中凍得更久。
##   箭矢：弓手的箭在雨裡飛得比較慢。
## 調整手感只要改下面的常數。

const RAIN_STAGES: Array[int] = [0, 2]
const SLIDE_ACCEL: float = 1500.0        # 越小越滑（px/秒平方）
const WET_FRICTION: float = 0.5          # 擊退後地面摩擦的倍率
const PUDDLE_SPEED: float = 0.62         # 積水裡的移動速度
const THUNDER_BONUS: float = 1.25
const FREEZE_BONUS: float = 1.4
const ARROW_SPEED: float = 0.78
const DROPS: int = 130

static var current: Weather

var puddles: Array[Dictionary] = []      # {pos, rx, ry, tex, flip}
var ink_rain: bool = false
var _drops: PackedVector3Array = PackedVector3Array()   # x、y 為畫面座標，z 為深度 0～1
var _t: float = 0.0
var _front: Node2D
var _rings: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()

static func raining() -> bool:
	return current != null and is_instance_valid(current)

## 站在哪一灘積水裡；沒有回傳空字典。
static func puddle_at(pos: Vector2) -> Dictionary:
	if raining():
		for p in current.puddles:
			var d: Vector2 = pos - (p["pos"] as Vector2)
			if (d.x / float(p["rx"])) ** 2 + (d.y / float(p["ry"])) ** 2 <= 1.0:
				return p
	return {}

static func thunder_scale() -> float:
	return THUNDER_BONUS if raining() else 1.0

static func freeze_bonus() -> float:
	return FREEZE_BONUS if raining() else 0.0

## 雷打進積水：同一灘水裡、還沒被這道雷打到的敵人一起觸電。
static func conduct(attacker: Actor25D, pos: Vector2, s: SkillData, dmg_scale: float, already: Array) -> int:
	var p: Dictionary = puddle_at(pos)
	if p.is_empty() or attacker == null:
		return 0
	var n: int = 0
	for e in attacker.get_tree().get_nodes_in_group("enemies"):
		var t: Actor25D = e as Actor25D
		if t == null or t in already or not t.is_hittable() or puddle_at(t.global_position) != p:
			continue
		CombatResolver.resolve_hit(attacker, t, s, 1 if t.global_position.x >= pos.x else -1, dmg_scale * 0.8, false)
		n += 1
	current._electrify(p)
	return n

func setup(stage_index: int, stage_len: float, section_w: float) -> void:
	current = self
	ink_rain = stage_index == 0
	z_index = -60
	_rng.seed = 100 + stage_index
	# 每個戰鬥區兩灘水，一灘偏上、一灘偏下，中間留得出乾地
	var sections: int = int(stage_len / section_w)
	for i in sections:
		for k in 2:
			var rx: float = _rng.randf_range(170.0, 235.0)
			puddles.append({
				"pos": Vector2(section_w * float(i) + (560.0 if k == 0 else 1310.0) + _rng.randf_range(-130.0, 130.0), (780.0 if (i + k) % 2 == 0 else 960.0) + _rng.randf_range(-24.0, 24.0)),
				"rx": rx, "ry": rx * 0.32, "tex": "puddle%d" % _rng.randi_range(1, 3), "flip": _rng.randf() < 0.5, "zap": 0.0})
	for i in DROPS:
		_drops.append(Vector3(_rng.randf_range(0.0, 2600.0), _rng.randf_range(-100.0, 1180.0), _rng.randf()))
	_front = Node2D.new()
	_front.z_index = 60
	_front.draw.connect(_draw_rain)
	add_child(_front)

func _exit_tree() -> void:
	if current == self:
		current = null

func _electrify(p: Dictionary) -> void:
	p["zap"] = 0.7
	AudioManager.sfx("zap")

func add_ring(pos: Vector2, size: float = 1.0) -> void:
	_rings.append({"pos": pos, "t": 0.0, "size": size})
	if _rings.size() > 90:
		_rings.pop_front()

func _view() -> Rect2:
	var vp: Vector2 = get_viewport_rect().size
	var c: Vector2 = get_viewport().get_camera_2d().get_screen_center_position() if get_viewport().get_camera_2d() else vp * 0.5
	return Rect2(c - vp * 0.5, vp)

func _process(delta: float) -> void:
	_t += delta
	var v: Rect2 = _view()
	var w: float = v.size.x + 260.0
	for i in _drops.size():
		var d: Vector3 = _drops[i]
		var sp: float = lerpf(1250.0, 2100.0, d.z)
		d.y += sp * delta
		d.x -= sp * 0.16 * delta
		if d.y > v.size.y + 60.0:
			d.y = _rng.randf_range(-160.0, -20.0)
			d.x = _rng.randf_range(0.0, w)
		_drops[i] = d
	# 雨點打在地面的漣漪
	for i in 2:
		if _rng.randf() < 0.85:
			var g := Vector2(v.position.x + _rng.randf_range(0.0, v.size.x), _rng.randf_range(FloorPlane.TOP - 20.0, FloorPlane.BOTTOM + 20.0))
			add_ring(g, 0.8 if puddle_at(g).is_empty() else 1.5)
	for r in _rings:
		r["t"] = float(r["t"]) + delta
	_rings = _rings.filter(func(r: Dictionary) -> bool: return float(r["t"]) < 0.45)
	for p in puddles:
		p["zap"] = maxf(0.0, float(p["zap"]) - delta)
	queue_redraw()
	_front.queue_redraw()

func _draw() -> void:
	var v: Rect2 = _view().grow(320.0)
	for p in puddles:
		var c: Vector2 = p["pos"]
		if not v.has_point(c):
			continue
		var tex: Texture2D = Fx.tx(p["tex"])
		var k := Vector2(float(p["rx"]) * 2.0 / (560.0 * 0.86), float(p["ry"]) * 2.0 / (250.0 * 0.80))
		draw_set_transform(c, 0.0, Vector2(-k.x if p["flip"] else k.x, k.y))
		draw_texture(tex, Vector2(-280, -125), Color(0.42, 0.42, 0.47, 0.95) if ink_rain else Color(0.92, 0.97, 1.0, 0.95))
		var z: float = p["zap"]
		if z > 0.0:
			draw_texture(tex, Vector2(-280, -125), Color(1.9, 1.7, 0.7, z * (0.6 + 0.4 * sin(_t * 70.0))))
			draw_set_transform(c)
			for i in 5:
				var a: float = _rng.randf() * TAU
				var q := PackedVector2Array([Vector2.ZERO])
				for j in range(1, 6):
					q.append(Vector2(cos(a) * float(p["rx"]), sin(a) * float(p["ry"])) * float(j) / 5.5 + Vector2(_rng.randf_range(-16, 16), _rng.randf_range(-8, 8)))
				draw_polyline(q, Color(1.0, 0.93, 0.55, z), 3.5)
	var col: Color = Color(0.86, 0.88, 0.92)
	for r in _rings:
		var u: float = float(r["t"]) / 0.45
		draw_set_transform(r["pos"], 0.0, Vector2(1.0, 0.38))
		draw_arc(Vector2.ZERO, (5.0 + 24.0 * u) * float(r["size"]), 0.0, TAU, 14, Color(col, 0.55 * (1.0 - u)), 2.4)
	draw_set_transform(Vector2.ZERO)

func _draw_rain() -> void:
	var o: Vector2 = _view().position - Vector2(60.0, 0.0)
	var dark := PackedVector2Array()
	var light := PackedVector2Array()
	for d in _drops:
		var l: float = lerpf(22.0, 58.0, d.z)
		var a: Vector2 = o + Vector2(d.x, d.y)
		var arr_dark: bool = ink_rain and d.z > 0.35
		if arr_dark:
			dark.append(a)
			dark.append(a + Vector2(-l * 0.16, l))
		else:
			light.append(a)
			light.append(a + Vector2(-l * 0.16, l))
	if dark.size() > 1:
		_front.draw_multiline(dark, Color(0.05, 0.05, 0.08, 0.50), 2.6)
	if light.size() > 1:
		_front.draw_multiline(light, Color(0.92, 0.95, 1.0, 0.42), 2.0)
