class_name InkRain
extends Node2D
## 墨雨傾城：整片戰場下墨雨，優先落在敵人身上，最後一波全場。

const DURATION: float = 3.4

var owner_player: Player25D
var _t: float = 0.0
var _next: float = 0.0
var _i: int = 0

func _physics_process(delta: float) -> void:
	_t += delta
	if not is_instance_valid(owner_player):
		queue_free()
		return
	if _t < DURATION and _t >= _next:
		_next += 0.075
		_i += 1
		var foes: Array[Node] = get_tree().get_nodes_in_group("enemies")
		var cam: Camera2D = get_viewport().get_camera_2d()
		var cx: float = cam.get_screen_center_position().x if cam else owner_player.global_position.x
		var pos := Vector2(cx + randf_range(-900, 900), randf_range(FloorPlane.TOP + 10.0, FloorPlane.BOTTOM - 5.0))
		if not foes.is_empty() and _i % 2 == 0:
			pos = (foes[(_i / 2) % foes.size()] as Node2D).global_position + Vector2(randf_range(-30, 30), randf_range(-10, 10))
		var s: SkillData = SkillData.make({"base_damage": 12.0, "radius": 92.0, "z_reach": 500.0, "hitstop_ms": 15, "poise_damage": 6.0, "stun": 0.2, "kind": SkillData.Kind.ULTIMATE, "guard_break": true, "fx": {"color": Color(0.6, 0.42, 0.95)}})
		ZoneAttack.spawn(owner_player, pos, s, 0.12, "rain")
	if _t >= DURATION + 0.2:
		var b: SkillData = SkillData.make({"base_damage": 34.0, "screen_wide": true, "radial": true, "knockback": Vector3(240, 0, 560), "hitstop_ms": 110, "poise_damage": 50.0, "causes_knockdown": true, "guard_break": true, "shake": 18.0, "kind": SkillData.Kind.ULTIMATE, "fx": {"color": Color(0.6, 0.42, 0.95)}})
		for e in CombatArea.strike(owner_player, owner_player.global_position, b):
			Fx.splat(get_parent(), e.global_position, 40.0, Color(0.12, 0.07, 0.2), 1.3, 0.5)
		CombatResolver.shake(18.0)
		AudioManager.sfx("ult_boom", 0.0, 0.9)
		queue_free()
