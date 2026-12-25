class_name Breakable
extends StaticBody2D
## 可破壞物件（木箱、酒罈、石燈）。被玩家攻擊範圍掃到就破裂。

@export var hp: int = 1

func _ready() -> void:
	add_to_group("breakables")

func hit_by(attacker: Actor25D) -> void:
	if attacker.team != Actor25D.Team.PLAYER:
		return
	hp -= 1
	if hp <= 0:
		queue_free()

static func break_in_area(attacker: Actor25D, center: Vector2, facing: int, s: SkillData) -> void:
	for n in attacker.get_tree().get_nodes_in_group("breakables"):
		var b: Breakable = n as Breakable
		if b == null or b.is_queued_for_deletion():
			continue
		var d: Vector2 = b.global_position - center
		var hit: bool = s.screen_wide
		if s.shape == SkillData.Shape.ELLIPSE:
			var ex: float = (d.x * float(facing) - s.offset) / (s.radius + 40.0)
			var ey: float = d.y / (s.radius * SkillData.GROUND_SQUASH + 24.0)
			hit = hit or ex * ex + ey * ey <= 1.0
		else:
			hit = hit or (d.x * float(facing) >= -s.back - 40.0 and d.x * float(facing) <= s.reach + 40.0 and absf(d.y) <= s.depth + 24.0)
		if hit:
			b.hit_by(attacker)
