class_name HeroKit
extends RefCounted
## 六俠招式表。每位角色有自己的普攻段數、範圍形狀、空中攻擊、絕技與奧義。
## 調整手感時只需要改這個檔案：reach 前方距離、back 身後、depth 縱深半寬、radius 圓形範圍。

static func combo(id: String) -> Array[SkillData]:
	var c: Color = Fx.HERO_COLOR.get(id, Color.WHITE)
	var list: Array = []
	match id:
		"tiebi":   # 三段重擊：慢、重、範圍大，出招不會被打斷
			list = [
				{"skill_name": "橫掃", "base_damage": 11.0, "reach": 225.0, "back": 40.0, "depth": 84.0, "knockback": Vector3(220, 0, 0), "poise_damage": 14.0, "hitstop_ms": 90, "hit_start": 0.20, "hit_end": 0.32, "cancel_at": 0.44, "total": 0.60, "step": 260.0, "armored": true, "fx": {"type": "slash", "reach": 250.0, "flat": 0.62}},
				{"skill_name": "劈岳", "base_damage": 15.0, "radius": 135.0, "offset": 125.0, "knockback": Vector3(180, 0, 250), "poise_damage": 24.0, "hitstop_ms": 120, "hit_start": 0.30, "hit_end": 0.40, "cancel_at": 0.54, "total": 0.72, "step": 200.0, "armored": true, "guard_break": true, "shake": 9.0, "fx": {"type": "quake", "reach": 220.0}},
				{"skill_name": "迴龍", "base_damage": 21.0, "radius": 240.0, "radial": true, "knockback": Vector3(480, 0, 380), "poise_damage": 40.0, "hitstop_ms": 120, "hit_start": 0.28, "hit_end": 0.50, "cancel_at": 0.70, "total": 0.86, "armored": true, "guard_break": true, "causes_knockdown": true, "shake": 12.0, "fx": {"type": "spin", "reach": 260.0}}]
		"yanzi":   # 五段快攻：距離短、收招快，最後一段穿身而過
			list = [
				{"skill_name": "左刃", "base_damage": 7.0, "reach": 138.0, "depth": 38.0, "knockback": Vector3(60, 0, 0), "poise_damage": 3.0, "hitstop_ms": 35, "hit_start": 0.05, "hit_end": 0.12, "cancel_at": 0.12, "total": 0.20, "step": 320.0, "fx": {"type": "slash", "reach": 150.0, "tex": "crescent_thin"}},
				{"skill_name": "右刃", "base_damage": 7.0, "reach": 138.0, "depth": 38.0, "knockback": Vector3(60, 0, 0), "poise_damage": 3.0, "hitstop_ms": 35, "hit_start": 0.05, "hit_end": 0.12, "cancel_at": 0.12, "total": 0.20, "step": 320.0, "fx": {"type": "slash", "reach": 150.0, "tex": "crescent_thin", "invert": true}},
				{"skill_name": "交剪", "base_damage": 8.0, "reach": 145.0, "depth": 46.0, "knockback": Vector3(80, 0, 0), "poise_damage": 4.0, "hitstop_ms": 40, "hit_start": 0.06, "hit_end": 0.14, "cancel_at": 0.14, "total": 0.22, "step": 340.0, "fx": {"type": "cross", "reach": 160.0}},
				{"skill_name": "旋羽", "base_damage": 5.0, "radius": 130.0, "hits": 2, "hit_gap": 0.09, "radial": true, "knockback": Vector3(40, 0, 0), "poise_damage": 4.0, "hitstop_ms": 35, "hit_start": 0.06, "hit_end": 0.22, "cancel_at": 0.22, "total": 0.30, "fx": {"type": "spin", "reach": 140.0}},
				{"skill_name": "穿雲", "base_damage": 17.0, "reach": 120.0, "back": 60.0, "depth": 50.0, "knockback": Vector3(260, 0, 340), "poise_damage": 14.0, "hitstop_ms": 80, "hit_start": 0.08, "hit_end": 0.28, "cancel_at": 0.34, "total": 0.44, "step": 1300.0, "causes_knockdown": true, "fx": {"type": "dash", "reach": 200.0}}]
		"hongxiu":   # 三段長鞭：最長距離，第二段回掃身後，第三段整圈
			list = [
				{"skill_name": "赤練", "base_damage": 9.0, "reach": 335.0, "depth": 36.0, "knockback": Vector3(90, 0, 0), "poise_damage": 5.0, "hitstop_ms": 45, "hit_start": 0.14, "hit_end": 0.24, "cancel_at": 0.26, "total": 0.42, "fx": {"type": "whip", "reach": 345.0}},
				{"skill_name": "回風", "base_damage": 10.0, "reach": 290.0, "back": 235.0, "depth": 62.0, "knockback": Vector3(150, 0, 0), "poise_damage": 7.0, "hitstop_ms": 50, "hit_start": 0.14, "hit_end": 0.32, "cancel_at": 0.32, "total": 0.48, "fx": {"type": "whip", "reach": 300.0, "back": 240.0}},
				{"skill_name": "紅輪", "base_damage": 18.0, "radius": 275.0, "radial": true, "knockback": Vector3(380, 0, 330), "poise_damage": 16.0, "hitstop_ms": 90, "hit_start": 0.18, "hit_end": 0.40, "cancel_at": 0.48, "total": 0.64, "causes_knockdown": true, "fx": {"type": "whip_circle", "reach": 285.0}}]
		"xuanji":   # 三段符擊：遠程，第三段往縱深方向散開三張
			var t: Dictionary = {"kind": "talisman", "speed": 820.0, "life": 0.85, "homing": 190.0, "x": 30.0}
			var fan: Array = []
			for vy in [-230.0, 0.0, 230.0]:
				var q: Dictionary = t.duplicate()
				q["vy"] = vy
				q["homing"] = 60.0
				fan.append(q)
			list = [
				{"skill_name": "引符", "base_damage": 9.0, "reach": 44.0, "back": 10.0, "depth": 34.0, "knockback": Vector3(90, 0, 0), "poise_damage": 5.0, "hitstop_ms": 40, "hit_start": 0.10, "hit_end": 0.16, "cancel_at": 0.22, "total": 0.34, "projectile": {"list": [t]}},
				{"skill_name": "追符", "base_damage": 9.0, "reach": 44.0, "back": 10.0, "depth": 34.0, "knockback": Vector3(110, 0, 0), "poise_damage": 5.0, "hitstop_ms": 40, "hit_start": 0.10, "hit_end": 0.16, "cancel_at": 0.22, "total": 0.34, "projectile": {"list": [t]}},
				{"skill_name": "三才符", "base_damage": 11.0, "reach": 44.0, "back": 10.0, "depth": 60.0, "knockback": Vector3(320, 0, 260), "poise_damage": 12.0, "hitstop_ms": 70, "hit_start": 0.16, "hit_end": 0.22, "cancel_at": 0.38, "total": 0.54, "causes_knockdown": true, "projectile": {"list": fan}}]
		"moying":   # 四段傘擊：戳、撐開推、旋、劈
			list = [
				{"skill_name": "點墨", "base_damage": 8.0, "reach": 178.0, "depth": 32.0, "knockback": Vector3(80, 0, 0), "poise_damage": 4.0, "hitstop_ms": 45, "hit_start": 0.10, "hit_end": 0.18, "cancel_at": 0.22, "total": 0.34, "step": 240.0, "fx": {"type": "thrust", "reach": 200.0}},
				{"skill_name": "撐傘", "base_damage": 9.0, "reach": 150.0, "depth": 74.0, "knockback": Vector3(460, 0, 0), "poise_damage": 10.0, "hitstop_ms": 60, "hit_start": 0.12, "hit_end": 0.22, "cancel_at": 0.28, "total": 0.42, "step": 180.0, "fx": {"type": "push", "reach": 170.0}},
				{"skill_name": "旋傘", "base_damage": 5.0, "radius": 172.0, "hits": 3, "hit_gap": 0.10, "radial": true, "knockback": Vector3(30, 0, 0), "poise_damage": 4.0, "hitstop_ms": 35, "hit_start": 0.10, "hit_end": 0.36, "cancel_at": 0.36, "total": 0.48, "step": 200.0, "fx": {"type": "spin", "reach": 185.0}},
				{"skill_name": "墨落", "base_damage": 18.0, "radius": 125.0, "offset": 110.0, "knockback": Vector3(340, 0, 340), "poise_damage": 18.0, "hitstop_ms": 95, "hit_start": 0.20, "hit_end": 0.30, "cancel_at": 0.42, "total": 0.58, "guard_break": true, "causes_knockdown": true, "shake": 8.0, "fx": {"type": "quake", "reach": 200.0}}]
		_:   # 青嵐：四段長劍，刺、撩、掃、挑
			list = [
				{"skill_name": "直刺", "base_damage": 8.0, "reach": 195.0, "depth": 32.0, "knockback": Vector3(90, 0, 0), "poise_damage": 4.0, "hitstop_ms": 45, "hit_start": 0.10, "hit_end": 0.18, "cancel_at": 0.22, "total": 0.34, "step": 280.0, "fx": {"type": "thrust", "reach": 215.0}},
				{"skill_name": "撩劍", "base_damage": 9.0, "reach": 180.0, "back": 20.0, "depth": 54.0, "knockback": Vector3(110, 0, 0), "poise_damage": 5.0, "hitstop_ms": 50, "hit_start": 0.10, "hit_end": 0.20, "cancel_at": 0.24, "total": 0.38, "step": 220.0, "fx": {"type": "slash", "reach": 205.0, "invert": true}},
				{"skill_name": "橫雲", "base_damage": 11.0, "reach": 190.0, "back": 70.0, "depth": 74.0, "knockback": Vector3(150, 0, 0), "poise_damage": 7.0, "hitstop_ms": 60, "hit_start": 0.12, "hit_end": 0.24, "cancel_at": 0.28, "total": 0.44, "step": 200.0, "fx": {"type": "slash", "reach": 225.0, "flat": 0.42}},
				{"skill_name": "挑月", "base_damage": 20.0, "reach": 185.0, "depth": 60.0, "knockback": Vector3(300, 0, 430), "poise_damage": 14.0, "hitstop_ms": 100, "hit_start": 0.14, "hit_end": 0.26, "cancel_at": 0.40, "total": 0.56, "step": 240.0, "causes_knockdown": true, "fx": {"type": "slash", "reach": 235.0, "flat": 0.95, "rot": -0.5}}]
	var out: Array[SkillData] = []
	for i in list.size():
		var d: Dictionary = list[i]
		d["combo_index"] = i
		if d.has("fx"):
			d["fx"]["color"] = c
		else:
			d["fx"] = {"type": "", "color": c}
		out.append(SkillData.make(d))
	return out

## 空中攻擊：type 決定特殊動作（plunge 下墜重擊、glide 緩降、dive 俯衝）。
static func air(id: String) -> SkillData:
	var c: Color = Fx.HERO_COLOR.get(id, Color.WHITE)
	match id:
		"tiebi":
			return SkillData.make({"skill_name": "千鈞墜", "base_damage": 18.0, "radius": 170.0, "radial": true, "knockback": Vector3(240, 0, 330), "hitstop_ms": 100, "causes_knockdown": true, "guard_break": true, "shake": 12.0, "fx": {"type": "quake", "reach": 260.0, "color": c, "air": "plunge"}})
		"yanzi":
			return SkillData.make({"skill_name": "掠水", "base_damage": 8.0, "reach": 120.0, "back": 30.0, "depth": 48.0, "hits": 2, "hit_gap": 0.12, "knockback": Vector3(120, 0, 0), "hitstop_ms": 40, "fx": {"type": "cross", "reach": 160.0, "color": c, "air": "dive"}})
		"hongxiu":
			return SkillData.make({"skill_name": "紅雨", "base_damage": 12.0, "radius": 210.0, "radial": true, "z_reach": 260.0, "knockback": Vector3(200, 0, 160), "hitstop_ms": 60, "fx": {"type": "whip_circle", "reach": 220.0, "color": c}})
		"xuanji":
			var l: Array = []
			for vy in [-110.0, 110.0]:
				l.append({"kind": "talisman", "speed": 780.0, "life": 0.7, "homing": 160.0, "vy": vy, "x": 20.0})
			return SkillData.make({"skill_name": "落符", "base_damage": 9.0, "reach": 40.0, "depth": 36.0, "z_reach": 260.0, "knockback": Vector3(140, 0, 0), "hitstop_ms": 45, "projectile": {"list": l}, "fx": {"type": "", "color": c}})
		"moying":
			return SkillData.make({"skill_name": "御風", "base_damage": 5.0, "radius": 160.0, "radial": true, "hits": 4, "hit_gap": 0.13, "z_reach": 240.0, "knockback": Vector3(60, 0, 0), "hitstop_ms": 30, "fx": {"type": "spin", "reach": 170.0, "color": c, "air": "glide"}})
	return SkillData.make({"skill_name": "回燕斬", "base_damage": 12.0, "reach": 175.0, "back": 40.0, "depth": 58.0, "z_reach": 230.0, "knockback": Vector3(180, 0, 0), "hitstop_ms": 60, "fx": {"type": "slash", "reach": 215.0, "flat": 0.9, "color": c}})

static func grab(id: String) -> SkillData:
	var m: float = 1.8 if id == "hongxiu" else 1.0      # 紅袖投擲最強
	return SkillData.make({"skill_name": "抓取投擲", "kind": SkillData.Kind.GRAB, "is_grab": true, "base_damage": 15.0 * m, "poise_damage": 20.0, "knockback": Vector3(520.0 * (1.35 if id == "hongxiu" else 1.0), 0, 320), "hitstop_ms": 100, "causes_knockdown": true, "guard_break": true})

const SKILL_COST: Dictionary = {"qinglan": 25.0, "tiebi": 30.0, "yanzi": 22.0, "hongxiu": 28.0, "xuanji": 30.0, "moying": 22.0}

static func skill_cost(id: String) -> float:
	return float(SKILL_COST.get(id, 25.0))

static func make_skill(p: Player25D) -> HeroMove:
	match p.hero_id:
		"tiebi": return HeroMoves.QuakeSkill.new(p)
		"yanzi": return HeroMoves.BlinkSkill.new(p)
		"hongxiu": return HeroMoves.PullSkill.new(p)
		"xuanji": return HeroMoves.ThunderSkill.new(p)
		"moying": return HeroMoves.CounterSkill.new(p)
	return HeroMoves.WaveSkill.new(p)

static func make_ultimate(p: Player25D) -> HeroMove:
	match p.hero_id:
		"tiebi": return HeroMoves.StrokeUlt.new(p)
		"yanzi": return HeroMoves.FeatherUlt.new(p)
		"hongxiu": return HeroMoves.RibbonUlt.new(p)
		"xuanji": return HeroMoves.ArrayUlt.new(p)
		"moying": return HeroMoves.RainUlt.new(p)
	return HeroMoves.FrostUlt.new(p)

## 依招式的 fx 設定播放揮擊特效。
static func play_fx(a: Actor25D, s: SkillData) -> void:
	var f: Dictionary = s.fx
	var c: Color = f.get("color", Color.WHITE)
	var r: float = float(f.get("reach", s.reach))
	var p: Node = Fx.parent_of(a)
	match String(f.get("type", "")):
		"slash":
			Fx.slash(a, r, c, f)
		"thrust":
			Fx.thrust(a, r, c)
		"cross":
			Fx.slash(a, r, c, {"tex": "crescent_thin", "rot": 0.35})
			Fx.slash(a, r, c, {"tex": "crescent_thin", "rot": -0.35, "invert": true})
		"spin":
			Fx.slash(a, r, c, {"tex": "crescent_full", "flat": 0.46, "fwd": 0.0, "h": 70.0, "life": maxf(0.24, s.hit_end - s.hit_start)})
		"quake":
			Fx.slash(a, r, c, {"flat": 1.05, "rot": 0.2})
			var q: Vector2 = a.global_position + Vector2(s.offset * float(a.facing), 0.0)
			Fx.ground_ring(p, q, s.radius * 1.1, Color(0.12, 0.10, 0.09, 0.9), 0.4)
			Fx.burst(p, "rock", q, 16.0, 5, Color(0.8, 0.8, 0.8), 260.0, 0.4, 0.16)
			AudioManager.sfx("quake", -8.0, 1.2)
		"push":
			Fx.sprite(p, "wave", a.global_position + Vector2(95.0 * float(a.facing), 0.0), {"h": 92.0, "color": Color(Fx.INK, 0.9), "scale": Vector2(0.75, 0.8), "life": 0.24, "grow": 0.5, "flip": a.facing})
			Fx.sprite(p, "wave", a.global_position + Vector2(85.0 * float(a.facing), 0.0), {"h": 92.0, "color": c, "scale": Vector2(0.6, 0.65), "life": 0.2, "grow": 0.5, "flip": a.facing, "bias": 6.0})
		"dash":
			Fx.thrust(a, 330.0, c)
			for i in 3:
				Fx.ghost(a, Color(c, 0.55 - 0.13 * float(i)), 0.2 + 0.08 * float(i))
		"whip":
			Fx.whip(a, r, float(f.get("back", 0.0)))
		"whip_circle":
			Fx.whip(a, r, 0.0, true, 0.34)
