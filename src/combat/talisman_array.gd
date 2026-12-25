class_name TalismanArray
extends Node2D
## 天罡符陣：留在地上的法陣，範圍內敵人持續受傷並變慢，最後爆發。

const RADIUS: float = 480.0
const DURATION: float = 4.2

var owner_player: Player25D
var _t: float = 0.0
var _tick: float = 0.0

func _ready() -> void:
	z_index = -7
	AudioManager.sfx("item_invincible")

func _physics_process(delta: float) -> void:
	_t += delta
	_tick -= delta
	if not is_instance_valid(owner_player):
		queue_free()
		return
	if _tick <= 0.0 and _t < DURATION:
		_tick = 0.34
		var s: SkillData = SkillData.make({"base_damage": 10.0, "radius": RADIUS, "z_reach": 500.0, "hitstop_ms": 0, "poise_damage": 3.0, "stun": 0.12, "kind": SkillData.Kind.ULTIMATE, "guard_break": true, "fx": {"color": Color(1, 0.82, 0.3)}})
		for e in CombatArea.strike(owner_player, global_position, s):
			e.slow(0.35, 0.6)
			if randf() < 0.4:
				Fx.bolt(get_parent(), e.global_position, Color(1, 0.85, 0.35), 5.0)
				if randf() < 0.5:
					Weather.conduct(owner_player, e.global_position, s, owner_player.damage_scale, [e])
	if _t >= DURATION:
		var b: SkillData = SkillData.make({"base_damage": 44.0, "radius": RADIUS + 60.0, "radial": true, "z_reach": 600.0, "knockback": Vector3(360, 0, 520), "hitstop_ms": 120, "poise_damage": 50.0, "causes_knockdown": true, "guard_break": true, "shake": 18.0, "kind": SkillData.Kind.ULTIMATE, "fx": {"color": Color(1, 0.82, 0.3)}})
		CombatArea.strike(owner_player, global_position, b)
		CombatResolver.shake(18.0)
		Fx.ground_ring(get_parent(), global_position, RADIUS + 60.0, Color(1, 0.82, 0.3), 0.6)
		Fx.burst(get_parent(), "talisman", global_position, 60.0, 16, Color.WHITE, 760.0, 0.8, 0.6)
		AudioManager.sfx("ult_boom")
		queue_free()
	queue_redraw()

func _draw() -> void:
	var a: float = clampf(_t / 0.3, 0.0, 1.0) * clampf((DURATION - _t) / 0.3 + 0.4, 0.0, 1.0)
	var k: float = RADIUS / 308.0 * lerpf(0.4, 1.0, 1.0 - pow(1.0 - clampf(_t / 0.35, 0.0, 1.0), 3.0))
	# 先旋轉再壓扁，法陣才像貼在地上轉
	draw_set_transform_matrix(Transform2D(0.0, Vector2(1.0, SkillData.GROUND_SQUASH), 0.0, Vector2.ZERO) * Transform2D(_t * 0.5, Vector2(k, k), 0.0, Vector2.ZERO))
	draw_texture(Fx.tx("array"), Vector2(-320, -320), Color(0.15, 0.10, 0.02, 0.55 * a))
	draw_texture(Fx.tx("array"), Vector2(-316, -326), Color(1.0, 0.82, 0.32, (0.75 + 0.2 * sin(_t * 9.0)) * a))
