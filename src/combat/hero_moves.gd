class_name HeroMoves
extends RefCounted
## 六俠的絕技（氣力一格左右）與無雙奧義（氣力全滿）。

const ULT: SkillData.Kind = SkillData.Kind.ULTIMATE

# ============ 青嵐：流雲劍氣／萬里霜天 ============
class WaveSkill extends HeroMove:
	var _cut: SkillData
	var _hit: Dictionary = {}
	func start() -> void:
		move_name = "流雲劍氣"
		_cut = mk({"base_damage": 10.0, "reach": 150.0, "back": 40.0, "depth": 56.0, "knockback": Vector3(120, 0, 0), "hitstop_ms": 50, "poise_damage": 10.0})
		a.ground_velocity.x = 1500.0 * float(a.facing)
		Fx.thrust(a, 360.0, color())
	func tick(dt: float) -> bool:
		t += dt
		if t < 0.24:
			if int(t * 60.0) % 4 == 0:
				Fx.ghost(a, Color(color(), 0.4), 0.22)
			for e in CombatArea.targets(a.get_tree(), a.team, a.global_position, a.facing, a.z_height, _cut):
				if not _hit.has(e):
					_hit[e] = true
					CombatResolver.resolve_hit(a, e, _cut)
		elif step == 0:
			step = 1
			a.ground_velocity.x = 0.0
			Fx.slash(a, 260.0, color(), {"flat": 0.9})
			AudioManager.sfx("swing_qinglan", 2.0, 0.8)
			var w: SkillData = mk({"base_damage": 17.0, "reach": 60.0, "back": 60.0, "depth": 74.0, "knockback": Vector3(300, 0, 260), "hitstop_ms": 70, "poise_damage": 18.0, "causes_knockdown": true, "z_reach": 220.0})
			InkProjectile.spawn(a, w, {"kind": "wave", "speed": 980.0, "life": 0.95, "pierce": true, "color": color(), "size": 1.15, "x": 90.0})
		return t >= 0.55

class FrostUlt extends HeroMove:
	func start() -> void:
		move_name = "萬里霜天"
		pose = "ult"
	func tick(dt: float) -> bool:
		t += dt
		every(0.07, 0.5, 20, _sword)
		if step == 20 and t >= 2.05:
			step = 21
			AudioManager.sfx("item_freeze", 2.0)
			for e in foes():
				e.freeze(2.6 + Weather.freeze_bonus())
				Fx.sprite(stage(), "glow", e.global_position, {"h": 80.0, "color": Color(0.6, 0.9, 1.0), "scale": Vector2(3, 3), "life": 0.5, "add": true})
		return t >= 2.3
	func _sword(i: int) -> void:
		var s: SkillData = mk({"base_damage": 17.0, "radius": 118.0, "knockback": Vector3(30, 0, 0), "hitstop_ms": 40, "poise_damage": 10.0, "guard_break": true}, ULT)
		var f: Array[Enemy25D] = foes()
		var pos: Vector2 = a.global_position + Vector2(randf_range(-700, 700), 0.0)
		pos.y = randf_range(FloorPlane.TOP + 20.0, FloorPlane.BOTTOM - 10.0)
		if not f.is_empty() and i % 5 != 4:      # 每五把有一把隨機落下，其餘輪流點名
			pos = f[(i - i / 5) % f.size()].global_position + Vector2(randf_range(-20, 20), randf_range(-8, 8))
		ZoneAttack.spawn(a, pos, s, 0.10, "sword")

# ============ 鐵筆：鎮山一擊／筆落山河 ============
class QuakeSkill extends HeroMove:
	func start() -> void:
		move_name = "鎮山一擊"
		a.temp_armor = true
		a.z_velocity = 760.0
		a.ground_velocity.x = 420.0 * float(a.facing)
		pose = "jump"
	func tick(dt: float) -> bool:
		t += dt
		if step == 0 and t >= 0.34:
			step = 1
			pose = "skill"
			a.z_velocity = -1500.0
		if step == 1 and a.is_on_ground():
			step = 2
			t = 0.5
			a.ground_velocity = Vector2.ZERO
			pose = "atk4"
			var s: SkillData = mk({"base_damage": 26.0, "radius": 340.0, "radial": true, "knockback": Vector3(260, 0, 520), "hitstop_ms": 120, "poise_damage": 50.0, "causes_knockdown": true, "guard_break": true, "shake": 20.0})
			strike(s, a.global_position)
			CombatResolver.shake(20.0)
			AudioManager.sfx("quake", 2.0)
			AudioManager.sfx("ult_boom", -8.0)
			Fx.ground_ring(stage(), a.global_position, 350.0, Color(0.10, 0.08, 0.07), 0.55)
			Fx.ground_ring(stage(), a.global_position, 220.0, Color(0.75, 0.58, 0.32, 0.9), 0.4)
			Fx.burst(stage(), "rock", a.global_position, 20.0, 12, Color(0.85, 0.82, 0.78), 560.0, 0.6, 0.3)
			Fx.splat(stage(), a.global_position, 20.0, Fx.INK, 2.0, 0.5)
		return step == 2 and t >= 0.95
	func stop() -> void:
		a.temp_armor = false

class StrokeUlt extends HeroMove:
	const LANES: Array[float] = [764.0, 869.0, 974.0]
	func start() -> void:
		move_name = "筆落山河"
		pose = "ult"
	func tick(dt: float) -> bool:
		t += dt
		every(0.32, 0.55, 3, func(i: int) -> void:
			var cam: Camera2D = a.get_viewport().get_camera_2d()
			var cx: float = cam.get_screen_center_position().x if cam else a.global_position.x
			var s: SkillData = mk({"base_damage": 34.0, "reach": 1300.0, "back": 1300.0, "depth": 66.0, "z_reach": 600.0, "knockback": Vector3(90, 0, 200), "hitstop_ms": 80, "poise_damage": 40.0, "guard_break": true, "shake": 14.0}, ULT)
			a.facing = 1 if i % 2 == 0 else -1
			ZoneAttack.spawn(a, Vector2(cx, LANES[i]), s, 0.06, "stroke"))
		if step == 3 and t >= 1.65:
			step = 4
			pose = "atk4"
			var s: SkillData = mk({"base_damage": 40.0, "screen_wide": true, "radial": true, "knockback": Vector3(320, 0, 620), "hitstop_ms": 140, "poise_damage": 60.0, "causes_knockdown": true, "guard_break": true, "shake": 24.0}, ULT)
			strike(s, a.global_position)
			AudioManager.sfx("ult_boom", 2.0)
			Fx.splat(stage(), a.global_position, 60.0, Fx.INK, 4.0, 0.7)
			Fx.ground_ring(stage(), a.global_position, 700.0, Fx.INK, 0.7)
		return t >= 2.2

# ============ 燕子：燕返／千羽歸巢 ============
class BlinkSkill extends HeroMove:
	func start() -> void:
		move_name = "燕返"
		a.set_invuln(&"skill", true, 0.5)
		var best: Enemy25D = null
		for e in foes():
			var dx: float = (e.global_position.x - a.global_position.x) * float(a.facing)
			if dx > -60.0 and dx < 660.0 and (best == null or dx > (best.global_position.x - a.global_position.x) * float(a.facing)):
				best = e      # 找最遠的，一路穿過去
		var from: Vector2 = a.global_position
		var to: Vector2 = from + Vector2(420.0 * float(a.facing), 0.0)
		if best:
			to = best.global_position + Vector2(82.0 * float(a.facing), 2.0)
		for i in 5:
			a.global_position = from.lerp(to, float(i) / 5.0)
			Fx.ghost(a, Color(color(), 0.25 + 0.1 * float(i)), 0.2 + 0.05 * float(i))
		a.global_position = to
		var mid: Vector2 = (from + to) * 0.5
		var s: SkillData = mk({"base_damage": 15.0, "reach": absf(to.x - from.x) * 0.5 + 40.0, "back": absf(to.x - from.x) * 0.5 + 40.0, "depth": 62.0, "knockback": Vector3(40, 0, 0), "hitstop_ms": 60, "poise_damage": 16.0, "stun": 0.55})
		strike(s, mid)
		Fx.sprite(stage(), "stroke", mid, {"h": 92.0, "color": color(), "scale": Vector2(absf(to.x - from.x) / 900.0 + 0.1, 0.2), "life": 0.3, "flip": a.facing})
		AudioManager.sfx("blink")
		a.set_facing(-a.facing)
		pose = "atk2"
	func tick(dt: float) -> bool:
		t += dt
		if step == 0 and t >= 0.16:
			step = 1
			pose = "atk4"
			var s: SkillData = mk({"base_damage": 26.0, "reach": 170.0, "back": 20.0, "depth": 56.0, "knockback": Vector3(340, 0, 300), "hitstop_ms": 90, "poise_damage": 24.0, "causes_knockdown": true, "guard_break": true})
			strike(s, a.global_position)
			Fx.slash(a, 200.0, color(), {"tex": "crescent_thin", "rot": 0.3})
			Fx.slash(a, 200.0, color(), {"tex": "crescent_thin", "rot": -0.3, "invert": true})
			AudioManager.sfx("swing_yanzi", 2.0, 0.85)
		return t >= 0.42

class FeatherUlt extends HeroMove:
	var _home: Vector2
	func start() -> void:
		move_name = "千羽歸巢"
		pose = "ult"
		_home = a.global_position
	func tick(dt: float) -> bool:
		t += dt
		every(0.10, 0.5, 14, _cut)
		if step == 14 and t >= 2.0:
			step = 15
			a.global_position = _home
			pose = "ult"
			var s: SkillData = mk({"base_damage": 38.0, "radius": 520.0, "radial": true, "z_reach": 600.0, "knockback": Vector3(420, 0, 480), "hitstop_ms": 130, "poise_damage": 50.0, "causes_knockdown": true, "guard_break": true, "shake": 16.0}, ULT)
			strike(s, a.global_position)
			Fx.burst(stage(), "feather", a.global_position, 90.0, 26, Color(0.75, 0.83, 1.0), 900.0, 0.9, 0.8)
			Fx.ground_ring(stage(), a.global_position, 520.0, color(), 0.5)
			AudioManager.sfx("ult_boom", 0.0, 1.25)
		return t >= 2.4
	func _cut(i: int) -> void:
		Fx.ghost(a, Color(color(), 0.6), 0.35)
		var f: Array[Enemy25D] = foes()
		var side: int = 1 if i % 2 == 0 else -1
		var pos: Vector2 = _home + Vector2(randf_range(-380, 380), randf_range(-90, 90))
		if not f.is_empty():
			pos = f[i % f.size()].global_position + Vector2(78.0 * float(-side), 2.0)
		a.global_position = pos
		a.set_facing(side)
		pose = "atk%d" % (i % 4 + 1)
		var s: SkillData = mk({"base_damage": 17.0, "reach": 170.0, "back": 30.0, "depth": 60.0, "z_reach": 500.0, "knockback": Vector3(20, 0, 0), "hitstop_ms": 25, "poise_damage": 8.0, "guard_break": true}, ULT)
		strike(s, a.global_position)
		Fx.slash(a, 210.0, color(), {"tex": "crescent_thin", "rot": randf_range(-0.7, 0.7), "invert": i % 2 == 1})
		Fx.burst(stage(), "feather", a.global_position, 90.0, 2, Color(0.75, 0.83, 1.0), 260.0, 0.6, 0.45)
		AudioManager.sfx("swing_yanzi", 0.0, 1.0 + 0.03 * float(i))
	func stop() -> void:
		a.global_position = _home

# ============ 紅袖：纏絲／紅袖漫天 ============
class PullSkill extends HeroMove:
	func start() -> void:
		move_name = "纏絲"
	func tick(dt: float) -> bool:
		t += dt
		if step == 0 and t >= 0.14:
			step = 1
			for i in 3:
				Fx.whip(a, 500.0, 0.0, false, 0.28 + 0.07 * float(i))
			var s: SkillData = mk({"base_damage": 13.0, "reach": 500.0, "back": 20.0, "depth": 135.0, "z_reach": 220.0, "pull": 95.0, "stun": 1.25, "hitstop_ms": 70, "poise_damage": 2.0, "guard_break": true})
			var n: int = strike(s, a.global_position).size()
			AudioManager.sfx("swing_hongxiu", 3.0, 0.8)
			if n > 0:
				AudioManager.sfx("grab")
		return t >= 0.50

class RibbonUlt extends HeroMove:
	func start() -> void:
		move_name = "紅袖漫天"
		pose = "ult"
	func tick(dt: float) -> bool:
		t += dt
		every(0.30, 0.5, 4, func(i: int) -> void:
			var s: SkillData = mk({"base_damage": 16.0, "radius": 640.0, "z_reach": 500.0, "hitstop_ms": 50, "poise_damage": 6.0, "stun": 0.7, "guard_break": true}, ULT)
			for e in strike(s, a.global_position):
				var off: Vector2 = e.global_position - a.global_position
				e.pull_to(a.global_position + off.normalized() * Vector2(120, 55), 0.26)
			Fx.whip(a, 420.0 + 60.0 * float(i), 0.0, true, 0.42)
			Fx.burst(stage(), "petal", a.global_position, 80.0, 12, Color(0.92, 0.2, 0.24), 640.0, 0.8, 0.55)
			AudioManager.sfx("swing_hongxiu", 2.0, 0.85 + 0.08 * float(i)))
		if step == 4 and t >= 1.85:
			step = 5
			var s: SkillData = mk({"base_damage": 58.0, "radius": 600.0, "radial": true, "z_reach": 600.0, "knockback": Vector3(620, 0, 520), "hitstop_ms": 140, "poise_damage": 60.0, "causes_knockdown": true, "guard_break": true, "shake": 18.0}, ULT)
			strike(s, a.global_position)
			for i in 3:
				Fx.whip(a, 600.0 - 90.0 * float(i), 0.0, true, 0.5)
			Fx.burst(stage(), "petal", a.global_position, 90.0, 34, Color(0.92, 0.2, 0.24), 1100.0, 1.1, 0.7)
			Fx.ground_ring(stage(), a.global_position, 620.0, color(), 0.6)
			AudioManager.sfx("ult_boom", 0.0, 1.1)
		return t >= 2.35

# ============ 玄機：五雷符／天罡符陣 ============
class ThunderSkill extends HeroMove:
	func start() -> void:
		move_name = "五雷符"
		Fx.burst(stage(), "talisman", a.global_position, 120.0, 5, Color.WHITE, 260.0, 0.6, 0.5)
	func tick(dt: float) -> bool:
		t += dt
		every(0.12, 0.16, 5, func(i: int) -> void:
			var f: Array[Enemy25D] = foes()
			var pos: Vector2 = a.global_position + Vector2((140.0 + 120.0 * float(i)) * float(a.facing), 0.0)
			if not f.is_empty():
				pos = f[i % f.size()].global_position
			var s: SkillData = mk({"base_damage": 15.0, "radius": 105.0, "z_reach": 500.0, "stun": 0.45, "hitstop_ms": 50, "poise_damage": 9.0, "guard_break": true})
			ZoneAttack.spawn(a, pos, s, 0.05, "thunder"))
		return t >= 0.82

class ArrayUlt extends HeroMove:
	func start() -> void:
		move_name = "天罡符陣"
		pose = "ult"
	func tick(dt: float) -> bool:
		t += dt
		if step == 0 and t >= 0.5:
			step = 1
			var n := TalismanArray.new()
			n.owner_player = a
			n.position = a.global_position
			stage().add_child(n)
		return t >= 1.1

# ============ 墨影：傘舞／墨雨傾城 ============
class CounterSkill extends HeroMove:
	var _done: bool = false
	func start() -> void:
		move_name = "傘舞"
		a.counter_stance = true
		a.counter_hit = false
		AudioManager.sfx("umbrella")
		Fx.ground_ring(stage(), a.global_position, 150.0, color(), 0.5)
	func tick(dt: float) -> bool:
		t += dt
		if not _done and a.counter_hit:
			_spin(true)
		elif not _done and t >= 0.85:
			_spin(false)
		return _done and t >= 0.45
	func _spin(success: bool) -> void:
		_done = true
		t = 0.0
		a.counter_stance = false
		a.set_invuln(&"skill", true, 0.6)
		pose = "ult" if success else "atk3"
		var r: float = 310.0 if success else 200.0
		var s: SkillData = mk({"base_damage": 40.0 if success else 16.0, "radius": r, "radial": true, "knockback": Vector3(460, 0, 420), "hitstop_ms": 120 if success else 60, "poise_damage": 40.0, "causes_knockdown": true, "guard_break": true, "z_reach": 260.0, "shake": 14.0 if success else 5.0})
		strike(s, a.global_position)
		Fx.slash(a, r, color(), {"tex": "crescent_full", "flat": 0.46, "fwd": 0.0, "h": 70.0, "life": 0.34})
		Fx.ground_ring(stage(), a.global_position, r, color(), 0.4)
		AudioManager.sfx("swing_moying", 3.0, 0.8)
		if success:
			Fx.label(stage(), a.global_position, 300.0, "反擊！", Color(0.85, 0.72, 1.0), 52)
			Fx.burst(stage(), "splat2", a.global_position, 90.0, 8, Color(0.2, 0.12, 0.32), 520.0, 0.5, 0.35)
			AudioManager.sfx("ult_boom", -6.0, 1.4)
	func stop() -> void:
		a.counter_stance = false

class RainUlt extends HeroMove:
	func start() -> void:
		move_name = "墨雨傾城"
		pose = "ult"
	func tick(dt: float) -> bool:
		t += dt
		if step == 0 and t >= 0.5:
			step = 1
			var n := InkRain.new()
			n.owner_player = a
			stage().add_child(n)
		return t >= 1.1
