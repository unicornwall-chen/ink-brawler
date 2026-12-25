class_name EnemyKit
extends RefCounted
## 敵人與頭目的能力表。調整打法只需要改這個檔案。
##
## 每個招式：type 類型、name、min/max 適用距離、y 縱深容許、windup 預警秒數、cd 冷卻、w 抽選權重、s 招式資料
## type：melee 近身、shoot 投射、pounce 撲擊、charge 衝鋒、cast 地面術、spin 旋轉、blink 瞬移、
##       ward 護罩、summon 召喚、lanes 橫排筆畫

static func _s(d: Dictionary) -> SkillData:
	if not d.has("hitstop_ms"):
		d["hitstop_ms"] = 60
	if not d.has("poise_damage"):
		d["poise_damage"] = 7.0
	return SkillData.make(d)

static func get_kit(kind: String) -> Dictionary:
	match kind:
		"mozu":      # 墨卒：近身劈砍，中距離突刺
			return {"hp": 1.0, "speed": 235.0, "dist": 105.0, "stride": 190.0, "atk": [
				{"type": "melee", "name": "劈砍", "min": 0, "max": 128, "y": 32, "windup": 0.40, "cd": 1.5, "w": 3, "s": _s({"base_damage": 8.0, "reach": 138.0, "depth": 40.0, "knockback": Vector3(160, 0, 0)}), "fx": "slash"},
				{"type": "melee", "name": "突刺", "min": 130, "max": 290, "y": 24, "windup": 0.52, "cd": 3.4, "w": 2, "step": 780.0, "s": _s({"base_damage": 10.0, "reach": 125.0, "depth": 28.0, "hit_end": 0.3, "knockback": Vector3(280, 0, 0)}), "fx": "thrust"}]}
		"mogong":    # 墨弓手：保持距離，對準縱深才放箭；被貼近會踢開
			return {"hp": 0.75, "speed": 215.0, "dist": 480.0, "min_dist": 330.0, "stride": 185.0, "ranged": true, "atk": [
				{"type": "shoot", "name": "墨矢", "min": 180, "max": 980, "y": 22, "windup": 0.68, "cd": 2.4, "w": 3, "aim": true, "s": _s({"base_damage": 9.0, "reach": 40.0, "back": 20.0, "depth": 20.0, "knockback": Vector3(170, 0, 0)}), "shots": [{"kind": "arrow", "speed": 920.0, "life": 1.3}], "sfx": "arrow"},
				{"type": "melee", "name": "踢擊", "min": 0, "max": 88, "y": 34, "windup": 0.34, "cd": 2.6, "w": 2, "s": _s({"base_damage": 5.0, "reach": 95.0, "depth": 36.0, "knockback": Vector3(420, 0, 0)}), "fx": "slash"}]}
		"moquan":    # 墨犬：繞圈後撲擊
			return {"hp": 0.65, "speed": 350.0, "dist": 230.0, "stride": 330.0, "sway": true, "atk": [
				{"type": "pounce", "name": "撲擊", "min": 130, "max": 460, "y": 150, "windup": 0.44, "cd": 2.1, "w": 3, "air": 0.42, "height": 130.0, "s": _s({"base_damage": 9.0, "radius": 78.0, "knockback": Vector3(220, 0, 0)}), "sfx": "growl"},
				{"type": "melee", "name": "撕咬", "min": 0, "max": 95, "y": 30, "windup": 0.28, "cd": 1.4, "w": 2, "s": _s({"base_damage": 6.0, "reach": 105.0, "depth": 34.0, "knockback": Vector3(90, 0, 0)}), "fx": "slash"}]}
		"moqi":      # 墨騎：沿同一條縱深衝鋒貫穿全場
			return {"hp": 1.35, "speed": 300.0, "dist": 430.0, "min_dist": 240.0, "stride": 360.0, "atk": [
				{"type": "charge", "name": "衝鋒", "min": 200, "max": 1300, "y": 40, "windup": 0.80, "cd": 3.4, "w": 4, "speed": 1080.0, "s": _s({"base_damage": 14.0, "reach": 110.0, "back": 60.0, "depth": 44.0, "knockback": Vector3(380, 0, 340), "causes_knockdown": true, "hitstop_ms": 90}), "sfx": "hoof"},
				{"type": "melee", "name": "槍刺", "min": 0, "max": 210, "y": 26, "windup": 0.44, "cd": 2.2, "w": 1, "s": _s({"base_damage": 9.0, "reach": 215.0, "depth": 28.0, "knockback": Vector3(240, 0, 0)}), "fx": "thrust"}]}
		"modun":     # 墨盾兵：正面擋住一般攻擊；要繞背、破防或擊倒技
			return {"hp": 1.3, "speed": 165.0, "dist": 112.0, "stride": 150.0, "guard": true, "atk": [
				{"type": "melee", "name": "盾擊", "min": 0, "max": 150, "y": 36, "windup": 0.52, "cd": 2.3, "w": 3, "step": 460.0, "s": _s({"base_damage": 9.0, "reach": 130.0, "depth": 48.0, "knockback": Vector3(520, 0, 180), "causes_knockdown": true}), "fx": "push"},
				{"type": "melee", "name": "錘落", "min": 0, "max": 150, "y": 40, "windup": 0.66, "cd": 3.2, "w": 2, "mark": true, "s": _s({"base_damage": 13.0, "radius": 105.0, "offset": 100.0, "knockback": Vector3(200, 0, 0), "shake": 6.0}), "fx": "slam"}]}
		"mofa":      # 墨法師：遠處在腳下畫圈，被接近就瞬移
			return {"hp": 0.7, "speed": 190.0, "dist": 560.0, "min_dist": 380.0, "stride": 240.0, "ranged": true, "atk": [
				{"type": "cast", "name": "墨爆", "min": 0, "max": 1200, "y": 999, "windup": 0.62, "cd": 2.7, "w": 3, "n": 1, "pattern": "target", "delay": 1.05, "style": "ink", "s": _s({"base_damage": 11.0, "radius": 104.0, "radial": true, "z_reach": 90.0, "knockback": Vector3(160, 0, 280), "causes_knockdown": true})},
				{"type": "cast", "name": "墨雨", "min": 0, "max": 1200, "y": 999, "windup": 0.85, "cd": 6.0, "w": 1, "n": 4, "pattern": "scatter", "delay": 1.1, "style": "ink", "s": _s({"base_damage": 10.0, "radius": 95.0, "radial": true, "z_reach": 90.0, "knockback": Vector3(140, 0, 240), "causes_knockdown": true})},
				{"type": "blink", "name": "墨遁", "min": 0, "max": 200, "y": 90, "windup": 0.16, "cd": 4.2, "w": 9, "dist": 560.0}]}
		"moyuan":    # 墨猿：遠遠跳砸，近身連揮
			return {"hp": 1.45, "speed": 270.0, "dist": 150.0, "stride": 300.0, "atk": [
				{"type": "pounce", "name": "泰山壓頂", "min": 230, "max": 820, "y": 400, "windup": 0.52, "cd": 3.8, "w": 3, "air": 0.66, "height": 340.0, "mark": true, "slam": true, "s": _s({"base_damage": 13.0, "radius": 140.0, "radial": true, "z_reach": 80.0, "knockback": Vector3(240, 0, 320), "causes_knockdown": true, "shake": 10.0}), "sfx": "growl"},
				{"type": "melee", "name": "連揮", "min": 0, "max": 135, "y": 40, "windup": 0.36, "cd": 1.9, "w": 3, "repeat": 2, "s": _s({"base_damage": 7.0, "reach": 140.0, "depth": 54.0, "knockback": Vector3(180, 0, 0)}), "fx": "slash"}]}
		"moseng":    # 墨僧：旋杖追擊、金鐘護同伴、掌波
			return {"hp": 1.2, "speed": 205.0, "dist": 150.0, "stride": 185.0, "atk": [
				{"type": "spin", "name": "旋杖", "min": 0, "max": 280, "y": 110, "windup": 0.55, "cd": 3.8, "w": 3, "dur": 1.35, "move": 235.0, "gap": 0.36, "s": _s({"base_damage": 7.0, "radius": 150.0, "radial": true, "knockback": Vector3(200, 0, 0)})},
				{"type": "shoot", "name": "掌波", "min": 150, "max": 520, "y": 40, "windup": 0.55, "cd": 3.0, "w": 2, "s": _s({"base_damage": 9.0, "reach": 46.0, "back": 40.0, "depth": 56.0, "knockback": Vector3(280, 0, 0)}), "shots": [{"kind": "palm", "speed": 560.0, "life": 0.8, "color": Color(0.85, 0.72, 0.42), "size": 0.8}], "sfx": "palm"},
				{"type": "ward", "name": "金鐘罩", "min": 0, "max": 2000, "y": 999, "windup": 0.75, "cd": 8.0, "w": 1}]}
	return _boss(kind)

static func _boss(kind: String) -> Dictionary:
	match kind:
		"boss_mozutoumu":      # 第 1 關：三連斬、突進、地裂波，血少時叫幫手
			return {"speed": 250.0, "dist": 130.0, "stride": 210.0, "atk": [
				{"type": "melee", "name": "三連斬", "min": 0, "max": 170, "y": 40, "windup": 0.5, "cd": 1.9, "w": 3, "repeat": 3, "gap": 0.26, "step": 260.0, "s": _s({"base_damage": 7.0, "reach": 185.0, "depth": 52.0, "knockback": Vector3(130, 0, 0)}), "fx": "slash"},
				{"type": "shoot", "name": "地裂斬", "min": 180, "max": 1000, "y": 60, "windup": 0.7, "cd": 3.6, "w": 2, "s": _s({"base_damage": 11.0, "reach": 60.0, "back": 60.0, "depth": 62.0, "knockback": Vector3(260, 0, 260), "causes_knockdown": true}), "shots": [{"kind": "wave", "speed": 680.0, "life": 1.4, "color": Color(0.30, 0.10, 0.08), "h": 70.0}]},
				{"type": "summon", "name": "召集", "min": 0, "max": 2000, "y": 999, "windup": 0.8, "cd": 16.0, "w": 2, "below": 0.6, "kind": "mozu", "n": 2}]}
		"boss_moquanwang":     # 第 2 關：三連撲、狂奔、嚎叫喚犬
			return {"speed": 360.0, "dist": 260.0, "stride": 380.0, "sway": true, "atk": [
				{"type": "pounce", "name": "三連撲", "min": 90, "max": 620, "y": 260, "windup": 0.55, "cd": 3.0, "w": 3, "air": 0.40, "height": 150.0, "repeat": 3, "s": _s({"base_damage": 9.0, "radius": 105.0, "knockback": Vector3(240, 0, 0)}), "sfx": "growl"},
				{"type": "charge", "name": "狂奔", "min": 200, "max": 1400, "y": 70, "windup": 0.75, "cd": 4.6, "w": 2, "speed": 1050.0, "s": _s({"base_damage": 12.0, "reach": 120.0, "back": 80.0, "depth": 54.0, "knockback": Vector3(320, 0, 320), "causes_knockdown": true})},
				{"type": "melee", "name": "裂咬", "min": 0, "max": 150, "y": 40, "windup": 0.36, "cd": 1.8, "w": 2, "s": _s({"base_damage": 10.0, "reach": 160.0, "depth": 48.0, "knockback": Vector3(200, 0, 0)}), "fx": "slash"},
				{"type": "summon", "name": "嚎叫", "min": 0, "max": 2000, "y": 999, "windup": 0.9, "cd": 18.0, "w": 2, "below": 0.65, "kind": "moquan", "n": 2}]}
		"boss_molouzhu":       # 第 3 關：三扇齊飛、瞬身背刺、狂風推人
			return {"speed": 270.0, "dist": 380.0, "min_dist": 200.0, "stride": 215.0, "atk": [
				{"type": "shoot", "name": "三扇齊飛", "min": 160, "max": 1200, "y": 120, "windup": 0.6, "cd": 2.6, "w": 3, "s": _s({"base_damage": 9.0, "reach": 50.0, "back": 40.0, "depth": 34.0, "knockback": Vector3(180, 0, 0)}), "shots": [{"kind": "fan", "speed": 620.0, "vy": -170.0, "life": 1.6}, {"kind": "fan", "speed": 680.0, "vy": 0.0, "life": 1.6}, {"kind": "fan", "speed": 620.0, "vy": 170.0, "life": 1.6}], "sfx": "arrow"},
				{"type": "blink", "name": "瞬身", "min": 0, "max": 1200, "y": 999, "windup": 0.4, "cd": 5.0, "w": 2, "behind": true, "then": {"type": "melee", "name": "扇刃", "windup": 0.42, "s": _s({"base_damage": 13.0, "reach": 165.0, "depth": 52.0, "knockback": Vector3(260, 0, 260), "causes_knockdown": true}), "fx": "slash"}},
				{"type": "melee", "name": "狂風", "min": 0, "max": 260, "y": 120, "windup": 0.62, "cd": 4.2, "w": 2, "mark": true, "s": _s({"base_damage": 5.0, "reach": 480.0, "depth": 150.0, "knockback": Vector3(1100, 0, 120), "causes_knockdown": true}), "fx": "gale"}]}
		"boss_moqijiang":      # 第 4 關：連續三道衝鋒、槍陣、箭雨
			return {"speed": 310.0, "dist": 460.0, "min_dist": 240.0, "stride": 380.0, "atk": [
				{"type": "charge", "name": "三路衝鋒", "min": 160, "max": 1500, "y": 999, "windup": 0.72, "cd": 4.4, "w": 4, "speed": 1250.0, "repeat": 3, "s": _s({"base_damage": 14.0, "reach": 130.0, "back": 80.0, "depth": 50.0, "knockback": Vector3(360, 0, 360), "causes_knockdown": true, "hitstop_ms": 90}), "sfx": "hoof"},
				{"type": "melee", "name": "連環槍", "min": 0, "max": 250, "y": 30, "windup": 0.46, "cd": 2.0, "w": 2, "repeat": 3, "gap": 0.2, "s": _s({"base_damage": 7.0, "reach": 260.0, "depth": 30.0, "knockback": Vector3(110, 0, 0)}), "fx": "thrust"},
				{"type": "cast", "name": "箭雨", "min": 0, "max": 1500, "y": 999, "windup": 0.7, "cd": 6.5, "w": 2, "n": 6, "pattern": "scatter", "delay": 1.0, "style": "ink", "s": _s({"base_damage": 10.0, "radius": 90.0, "radial": true, "z_reach": 200.0, "knockback": Vector3(100, 0, 0)})}]}
		"boss_moduntongling":  # 第 5 關：巨盾擋正面、盾衝、震地
			return {"speed": 185.0, "dist": 135.0, "stride": 170.0, "guard": true, "atk": [
				{"type": "charge", "name": "巨盾衝撞", "min": 180, "max": 1200, "y": 60, "windup": 0.85, "cd": 4.4, "w": 3, "speed": 820.0, "s": _s({"base_damage": 14.0, "reach": 130.0, "back": 40.0, "depth": 66.0, "knockback": Vector3(520, 0, 300), "causes_knockdown": true})},
				{"type": "melee", "name": "震地錘", "min": 0, "max": 210, "y": 90, "windup": 0.78, "cd": 3.0, "w": 3, "mark": true, "s": _s({"base_damage": 16.0, "radius": 260.0, "radial": true, "z_reach": 60.0, "knockback": Vector3(320, 0, 360), "causes_knockdown": true, "shake": 14.0}), "fx": "slam"},
				{"type": "melee", "name": "盾擊", "min": 0, "max": 160, "y": 44, "windup": 0.44, "cd": 1.8, "w": 2, "step": 420.0, "s": _s({"base_damage": 9.0, "reach": 165.0, "depth": 58.0, "knockback": Vector3(460, 0, 0)}), "fx": "push"}]}
		"boss_moshajiangjun":  # 第 6 關：大刀橫掃、沙捲、拖刀斬
			return {"speed": 255.0, "dist": 220.0, "stride": 205.0, "atk": [
				{"type": "melee", "name": "橫掃千軍", "min": 0, "max": 260, "y": 90, "windup": 0.62, "cd": 2.5, "w": 3, "mark": true, "s": _s({"base_damage": 14.0, "reach": 285.0, "back": 130.0, "depth": 105.0, "knockback": Vector3(300, 0, 0)}), "fx": "slash"},
				{"type": "shoot", "name": "流沙捲", "min": 200, "max": 1500, "y": 999, "windup": 0.8, "cd": 5.0, "w": 3, "s": _s({"base_damage": 8.0, "radius": 74.0, "z_reach": 260.0, "knockback": Vector3(60, 0, 340), "causes_knockdown": true}), "shots": [{"kind": "tornado", "speed": 250.0, "vy": -90.0, "homing": 70.0, "life": 5.0, "pierce": true, "rehit": 1.2, "h": 40.0, "color": Color(0.50, 0.40, 0.27)}, {"kind": "tornado", "speed": 330.0, "vy": 90.0, "life": 5.0, "pierce": true, "rehit": 1.2, "h": 40.0, "color": Color(0.38, 0.30, 0.20)}], "sfx": "wind"},
				{"type": "charge", "name": "拖刀斬", "min": 240, "max": 1200, "y": 60, "windup": 0.6, "cd": 4.0, "w": 2, "speed": 1150.0, "dist": 620.0, "s": _s({"base_damage": 15.0, "reach": 190.0, "back": 60.0, "depth": 58.0, "knockback": Vector3(300, 0, 360), "causes_knockdown": true})}]}
		"boss_moyuanwang":     # 第 7 關：連續三跳、投石、捶地
			return {"speed": 290.0, "dist": 190.0, "stride": 330.0, "atk": [
				{"type": "pounce", "name": "三連壓頂", "min": 200, "max": 1300, "y": 999, "windup": 0.55, "cd": 4.2, "w": 3, "air": 0.62, "height": 400.0, "repeat": 3, "mark": true, "slam": true, "s": _s({"base_damage": 14.0, "radius": 175.0, "radial": true, "z_reach": 80.0, "knockback": Vector3(260, 0, 360), "causes_knockdown": true, "shake": 13.0}), "sfx": "growl"},
				{"type": "cast", "name": "擲石", "min": 240, "max": 1500, "y": 999, "windup": 0.6, "cd": 3.6, "w": 3, "n": 3, "pattern": "chase", "delay": 0.95, "style": "rock", "s": _s({"base_damage": 12.0, "radius": 105.0, "radial": true, "z_reach": 200.0, "knockback": Vector3(200, 0, 280), "causes_knockdown": true})},
				{"type": "melee", "name": "狂捶", "min": 0, "max": 200, "y": 70, "windup": 0.5, "cd": 2.2, "w": 3, "repeat": 3, "gap": 0.3, "s": _s({"base_damage": 9.0, "radius": 180.0, "offset": 70.0, "knockback": Vector3(180, 0, 0), "shake": 7.0}), "fx": "slam"}]}
		"boss_moranfangzhang": # 第 8 關：落鐘、旋杖、三掌波、金鐘罩
			return {"speed": 220.0, "dist": 260.0, "stride": 210.0, "atk": [
				{"type": "cast", "name": "落鐘", "min": 0, "max": 1500, "y": 999, "windup": 0.7, "cd": 4.4, "w": 3, "n": 3, "pattern": "chase", "delay": 1.15, "style": "bell", "s": _s({"base_damage": 15.0, "radius": 150.0, "z_reach": 300.0, "stun": 0.9, "hitstop_ms": 100})},
				{"type": "shoot", "name": "三才掌", "min": 180, "max": 1200, "y": 130, "windup": 0.58, "cd": 3.0, "w": 3, "s": _s({"base_damage": 10.0, "reach": 50.0, "back": 40.0, "depth": 52.0, "knockback": Vector3(300, 0, 0)}), "shots": [{"kind": "palm", "speed": 620.0, "y": -105.0, "life": 1.5, "color": Color(0.92, 0.76, 0.40)}, {"kind": "palm", "speed": 720.0, "life": 1.5, "color": Color(0.92, 0.76, 0.40)}, {"kind": "palm", "speed": 620.0, "y": 105.0, "life": 1.5, "color": Color(0.92, 0.76, 0.40)}], "sfx": "palm"},
				{"type": "spin", "name": "伏魔杖", "min": 0, "max": 340, "y": 160, "windup": 0.6, "cd": 4.0, "w": 3, "dur": 1.9, "move": 290.0, "gap": 0.38, "s": _s({"base_damage": 8.0, "radius": 205.0, "radial": true, "knockback": Vector3(240, 0, 0)})},
				{"type": "ward", "name": "金鐘罩", "min": 0, "max": 2000, "y": 999, "windup": 0.8, "cd": 14.0, "w": 2, "hits": 6}]}
		"boss_moshaxianfeng":  # 第 9 關：巨劍劈線、劍波三連、突進
			return {"speed": 250.0, "dist": 210.0, "stride": 200.0, "atk": [
				{"type": "melee", "name": "斷岳", "min": 0, "max": 360, "y": 50, "windup": 0.78, "cd": 3.0, "w": 3, "mark": true, "s": _s({"base_damage": 20.0, "reach": 430.0, "depth": 62.0, "knockback": Vector3(320, 0, 380), "causes_knockdown": true, "shake": 14.0}), "fx": "cleave"},
				{"type": "shoot", "name": "血浪三疊", "min": 180, "max": 1500, "y": 130, "windup": 0.62, "cd": 3.8, "w": 3, "repeat": 3, "gap": 0.34, "aim": true, "s": _s({"base_damage": 10.0, "reach": 60.0, "back": 50.0, "depth": 66.0, "knockback": Vector3(220, 0, 0)}), "shots": [{"kind": "wave", "speed": 860.0, "life": 1.5, "color": Color(0.72, 0.08, 0.08), "pierce": true}]},
				{"type": "charge", "name": "血影突", "min": 200, "max": 1500, "y": 999, "windup": 0.55, "cd": 4.0, "w": 2, "speed": 1500.0, "repeat": 2, "s": _s({"base_damage": 14.0, "reach": 150.0, "back": 90.0, "depth": 52.0, "knockback": Vector3(260, 0, 320), "causes_knockdown": true})},
				{"type": "melee", "name": "迴旋斬", "min": 0, "max": 220, "y": 110, "windup": 0.5, "cd": 2.6, "w": 2, "s": _s({"base_damage": 13.0, "radius": 235.0, "radial": true, "knockback": Vector3(320, 0, 0)}), "fx": "spin"}]}
		"boss_mosha_p1":       # 第 10 關第一階段：大筆畫出橫排、連環墨圈、瞬移
			return {"speed": 260.0, "dist": 360.0, "min_dist": 180.0, "stride": 280.0, "atk": [
				{"type": "lanes", "name": "潑墨橫斷", "min": 0, "max": 2000, "y": 999, "windup": 0.6, "cd": 5.0, "w": 3, "rows": 4, "pick": 2, "delay": 1.0, "s": _s({"base_damage": 16.0, "reach": 1500.0, "back": 1500.0, "depth": 44.0, "z_reach": 120.0, "knockback": Vector3(120, 0, 300), "causes_knockdown": true})},
				{"type": "cast", "name": "連環墨圈", "min": 0, "max": 2000, "y": 999, "windup": 0.55, "cd": 3.8, "w": 3, "n": 5, "pattern": "chase", "delay": 0.85, "style": "ink", "s": _s({"base_damage": 12.0, "radius": 118.0, "radial": true, "z_reach": 90.0, "knockback": Vector3(150, 0, 280), "causes_knockdown": true})},
				{"type": "blink", "name": "墨影步", "min": 0, "max": 1500, "y": 999, "windup": 0.35, "cd": 6.0, "w": 2, "behind": true, "then": {"type": "melee", "name": "血筆", "windup": 0.45, "s": _s({"base_damage": 15.0, "reach": 215.0, "depth": 62.0, "knockback": Vector3(300, 0, 300), "causes_knockdown": true}), "fx": "slash"}},
				{"type": "melee", "name": "揮毫", "min": 0, "max": 230, "y": 60, "windup": 0.5, "cd": 2.2, "w": 3, "repeat": 2, "gap": 0.3, "s": _s({"base_damage": 11.0, "reach": 235.0, "back": 60.0, "depth": 76.0, "knockback": Vector3(220, 0, 0)}), "fx": "slash"}]}
		"boss_mosha_p2":       # 第 10 關第二階段：只留一排安全、龍捲、召喚、跳砸
			return {"speed": 310.0, "dist": 300.0, "min_dist": 140.0, "stride": 260.0, "atk": [
				{"type": "lanes", "name": "墨海滔天", "min": 0, "max": 2000, "y": 999, "windup": 0.55, "cd": 5.4, "w": 3, "rows": 4, "pick": 3, "delay": 1.05, "s": _s({"base_damage": 18.0, "reach": 1500.0, "back": 1500.0, "depth": 44.0, "z_reach": 120.0, "knockback": Vector3(120, 0, 320), "causes_knockdown": true})},
				{"type": "shoot", "name": "黑龍捲", "min": 0, "max": 2000, "y": 999, "windup": 0.6, "cd": 5.0, "w": 3, "s": _s({"base_damage": 10.0, "radius": 78.0, "z_reach": 260.0, "knockback": Vector3(60, 0, 360), "causes_knockdown": true}), "shots": [{"kind": "tornado", "speed": 300.0, "vy": -120.0, "life": 4.5, "pierce": true, "rehit": 1.2, "h": 40.0, "color": Color(0.16, 0.10, 0.20)}, {"kind": "tornado", "speed": 240.0, "vy": 0.0, "life": 4.5, "pierce": true, "rehit": 1.2, "h": 40.0, "color": Color(0.20, 0.08, 0.10)}, {"kind": "tornado", "speed": 300.0, "vy": 120.0, "life": 4.5, "pierce": true, "rehit": 1.2, "h": 40.0, "color": Color(0.16, 0.10, 0.20)}], "sfx": "wind"},
				{"type": "pounce", "name": "墨龍墜", "min": 160, "max": 1500, "y": 999, "windup": 0.5, "cd": 3.8, "w": 3, "air": 0.6, "height": 420.0, "repeat": 2, "mark": true, "slam": true, "s": _s({"base_damage": 16.0, "radius": 190.0, "radial": true, "z_reach": 80.0, "knockback": Vector3(280, 0, 380), "causes_knockdown": true, "shake": 14.0})},
				{"type": "melee", "name": "裂爪", "min": 0, "max": 200, "y": 60, "windup": 0.4, "cd": 1.8, "w": 3, "repeat": 3, "gap": 0.24, "s": _s({"base_damage": 9.0, "reach": 215.0, "back": 50.0, "depth": 74.0, "knockback": Vector3(160, 0, 0)}), "fx": "slash"},
				{"type": "summon", "name": "喚傀", "min": 0, "max": 2000, "y": 999, "windup": 0.8, "cd": 18.0, "w": 1, "kind": "moquan", "n": 2}]}
	return get_kit("mozu")
