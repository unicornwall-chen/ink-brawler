class_name FxWhip
extends Node2D
## 長鞭軌跡：由手部甩出，末端最細；可往前甩、前後掃、或整圈旋轉。

var actor: Actor25D
var reach: float = 330.0
var back: float = 0.0
var circle: bool = false
var life: float = 0.26
var facing: int = 1
var _t: float = 0.0

func _process(delta: float) -> void:
	_t += delta
	if _t >= life or actor == null or not is_instance_valid(actor):
		queue_free()
		return
	position = actor.global_position + Vector2(0.0, 5.0)
	queue_redraw()

func _draw() -> void:
	var u: float = _t / life
	var h: float = 95.0
	if actor and is_instance_valid(actor):
		h = actor.z_height + 95.0 * actor.view_scale / 1.55
	for trail in 4:
		var uu: float = clampf(u - float(trail) * 0.07, 0.0, 1.0)
		var pts: PackedVector2Array = PackedVector2Array()
		var n: int = 22
		for i in n + 1:
			var s: float = float(i) / float(n)
			var p: Vector2
			if circle:
				var ang: float = TAU * (uu * 1.15) - s * 1.9 - 0.4
				p = Vector2(cos(ang) * reach * s * float(facing), sin(ang) * reach * s * SkillData.GROUND_SQUASH - h * (1.0 - 0.55 * s))
			else:
				var sweep: float = lerpf(-1.25, 0.25, 1.0 - pow(1.0 - uu, 2.6))
				var ext: float = lerpf(0.35, 1.0, sin(minf(uu * 1.25, 1.0) * PI * 0.5))
				var ang2: float = sweep * (1.0 - s * 0.55) + sin(s * 7.0 - uu * 9.0) * 0.16 * (1.0 - uu)
				p = Vector2(cos(ang2) * reach * ext * s * float(facing), sin(ang2) * reach * 0.62 * s - h + 45.0 * s * uu)
				if back > 60.0 and uu > 0.45:
					p.x = lerpf(p.x, -back * s * float(facing), smoothstep(0.45, 0.9, uu))
			pts.append(p)
		var a: float = (1.0 - u * u) * (1.0 - float(trail) * 0.24)
		for i in n:
			var w: float = lerpf(9.0, 2.0, float(i) / float(n)) * (1.0 - float(trail) * 0.12)
			draw_line(pts[i], pts[i + 1], Color(0.10, 0.03, 0.04, a * 0.8), w + 4.0, true)
			draw_line(pts[i], pts[i + 1], Color(0.84, 0.12, 0.14, a), w, true)
