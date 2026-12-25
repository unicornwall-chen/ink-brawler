class_name HeroMove
extends RefCounted
## 絕技與奧義的執行器。start 開始、tick 每個物理影格呼叫並回傳是否結束、stop 收尾（被打斷也會呼叫）。

var a: Player25D
var t: float = 0.0
var step: int = 0
var pose: String = "skill"
var move_name: String = ""

func _init(p: Player25D) -> void:
	a = p

func start() -> void:
	pass

func tick(_dt: float) -> bool:
	return true

func stop() -> void:
	pass

func stage() -> Node:
	return Fx.parent_of(a)

func color() -> Color:
	return Fx.HERO_COLOR.get(a.hero_id, Color.WHITE)

func foes() -> Array[Enemy25D]:
	var out: Array[Enemy25D] = []
	for n in a.get_tree().get_nodes_in_group("enemies"):
		var e: Enemy25D = n as Enemy25D
		if e and e.is_hittable():
			out.append(e)
	var from: Vector2 = a.global_position
	out.sort_custom(func(x: Enemy25D, y: Enemy25D) -> bool: return from.distance_squared_to(x.global_position) < from.distance_squared_to(y.global_position))
	return out

func mk(d: Dictionary, kind: SkillData.Kind = SkillData.Kind.SKILL) -> SkillData:
	d["kind"] = kind
	if not d.has("fx"):
		d["fx"] = {"color": color()}
	return SkillData.make(d)

func strike(s: SkillData, center: Vector2) -> Array[Actor25D]:
	Breakable.break_in_area(a, center, a.facing, s)
	return CombatArea.strike(a, center, s)

## 每隔 gap 秒執行一次，用 step 記錄次數。
func every(gap: float, from: float, times: int, cb: Callable) -> void:
	while step < times and t >= from + gap * float(step):
		var i: int = step
		step += 1
		cb.call(i)
