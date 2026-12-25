class_name Enemy25D
extends Actor25D
## 敵人：在平面戰場上走位、包抄，拿到攻擊權才上前出手。
## 會什麼招、怎麼走位，全部由 EnemyKit 的能力表決定。

enum AI { MOVE, ATTACK, RECOVER }
enum Entry { WALK_IN, FROM_SKY, BREAK_DOOR }

@export var is_boss: bool = false
@export var score_value: int = 100

var kind: String = "mozu"
var kit: Dictionary = {}
var ai_state: AI = AI.MOVE
var target: Player25D
var entering: bool = false
## 戰鬥區左右界。進場後不會再被打出畫面外，避免玩家找不到最後一隻敵人。
var arena: Vector2 = Vector2.ZERO
var cooldown_mult: float = 1.0
var windup_mult: float = 1.0
var ward_hits: int = 0
var guard_left: int = 5            # 盾兵連續擋幾下後盾會被打開
var _guard_down: float = 0.0

var _in_arena: bool = false
var _cooldown: float = 0.6
var _cds: Dictionary = {}          # 招式名 -> 剩餘冷卻
var _want: Dictionary = {}         # 目前打算用的招式
var _want_t: float = 0.0
var _side: float = 1.0
var _lane: float = 0.0
var _lane_t: float = 0.0
var _clock: float = 0.0

# 出手中的狀態
var _atk: Dictionary = {}
var _phase: String = ""            # windup / act / recover
var _pt: float = 0.0
var _rep: int = 0
var _from: Vector2 = Vector2.ZERO
var _dest: Vector2 = Vector2.ZERO
var _dir: int = 1
var _hit: Dictionary = {}
var _gap_t: float = 0.0
var _marks: Array[Node] = []

func _ready() -> void:
	super._ready()
	team = Team.ENEMY
	add_to_group("actors")
	add_to_group("enemies")
	_side = 1.0 if randf() > 0.5 else -1.0
	_lane = randf_range(-1.0, 1.0)
	died.connect(_on_died)
	damaged.connect(_on_hurt_voice)
	setup_kind(kind)

func setup_kind(k: String) -> void:
	kind = k
	kit = EnemyKit.get_kit(k)
	walk_speed = float(kit.get("speed", 220.0))
	_cds.clear()
	for a in kit["atk"]:
		_cds[a["name"]] = randf_range(0.2, 1.0) + (4.0 if a["type"] in ["summon", "ward"] else 0.0)
	_want = {}

func setup_entry(mode: Entry, from: Vector2) -> void:
	global_position = from
	match mode:
		Entry.FROM_SKY:
			z_height = 560.0
			z_velocity = 0.0
			entering = true
			set_invuln(&"entry", true)
		_:
			entering = false

func is_winding_up() -> bool:
	return ai_state == AI.ATTACK and _phase == "windup"

func is_striking() -> bool:
	return ai_state == AI.ATTACK and _phase == "act"

func windup_ratio() -> float:
	return clampf(_pt / maxf(_windup(), 0.01), 0.0, 1.0)

func _windup() -> float:
	return float(_atk.get("windup", 0.4)) * windup_mult

func _physics_process(delta: float) -> void:
	_clock += delta
	_guard_down = maxf(0.0, _guard_down - delta)
	if entering:
		super._physics_process(delta)
		if is_on_ground():
			entering = false
			set_invuln(&"entry", false)
			Fx.ground_ring(Fx.parent_of(self), global_position, 90.0, Color(Fx.INK, 0.8), 0.3)
			AudioManager.sfx("land")
		return
	if alive and not is_frozen():
		_think(delta * slow_mult)
	super._physics_process(delta)
	_keep_in_arena()

func _keep_in_arena() -> void:
	if arena == Vector2.ZERO:
		return
	if not _in_arena:
		_in_arena = global_position.x > arena.x + 60.0 and global_position.x < arena.y - 60.0
		speed_mult = 1.0 if _in_arena else 2.0
	else:
		global_position.x = clampf(global_position.x, arena.x + 40.0, arena.y - 40.0)

func _pick_target() -> void:
	var best: Player25D = null
	var best_d: float = INF
	for n in get_tree().get_nodes_in_group("players"):
		var p: Player25D = n as Player25D
		if p and p.alive:
			var d: float = global_position.distance_to(p.global_position)
			if d < best_d:
				best_d = d
				best = p
	target = best

# ---------------- 思考 ----------------
func _think(delta: float) -> void:
	for k in _cds:
		_cds[k] = maxf(0.0, float(_cds[k]) - delta)
	if state_machine and state_machine.current_name() in ["Hurt", "Knockdown", "WakeUp"]:
		move_input = Vector2.ZERO
		_cancel_attack()
		return
	_pick_target()
	if target == null:
		move_input = Vector2.ZERO
		_cancel_attack()
		return
	if ai_state == AI.ATTACK:
		_run_attack(delta)
		return
	_cooldown = maxf(0.0, _cooldown - delta)
	_move_think(delta)

func _move_think(delta: float) -> void:
	var to: Vector2 = target.global_position - global_position
	var dist: float = absf(to.x)
	_lane_t -= delta
	if _lane_t <= 0.0:
		# 每隔一陣子換位置：站到人少的那一側、換一條縱深，形成包圍
		_lane_t = randf_range(1.6, 3.2)
		_lane = randf_range(-1.0, 1.0)
		var left: int = 0
		var right: int = 0
		for n in get_tree().get_nodes_in_group("enemies"):
			if n != self and (n as Node2D).global_position.x < target.global_position.x:
				left += 1
			elif n != self:
				right += 1
		if absi(left - right) >= 1:
			_side = -1.0 if left < right else 1.0
	_want_t -= delta
	if _want.is_empty() or _want_t <= 0.0:
		_want = _choose_attack(dist)
		_want_t = 2.6
	var engaged: bool = _cooldown <= 0.0 and not _want.is_empty() and _in_arena and AIManager.request_token(self)
	var goal: Vector2
	if engaged:
		# 有攻擊權：走到招式適合的距離並對齊縱深
		var lo: float = float(_want["min"])
		var hi: float = float(_want["max"])
		if dist >= lo and dist <= hi and absf(to.y) <= float(_want["y"]) and _ready_to_hit(to):
			_begin_attack(_want)
			return
		var s: float = -signf(to.x) if to.x != 0.0 else _side
		var want_d: float = clampf(dist, lo + 8.0, minf(hi * 0.82, 700.0))
		goal = target.global_position + Vector2(s * want_d, 0.0)
		if arena != Vector2.ZERO and (goal.x < arena.x + 60.0 or goal.x > arena.y - 60.0):
			goal.x = target.global_position.x - s * want_d
	else:
		# 沒攻擊權：在外圈繞，散開在不同縱深
		var ring: float = maxf(float(kit.get("dist", 120.0)) + 110.0, 230.0)
		goal = target.global_position + Vector2(_side * ring, _lane * 150.0)
		if arena != Vector2.ZERO and (goal.x < arena.x + 60.0 or goal.x > arena.y - 60.0):
			_side = -_side
			goal.x = target.global_position.x + _side * ring
	if FloorPlane.enabled:
		goal.y = FloorPlane.clamp_y(goal.y, 14.0)
	if not _in_arena and arena != Vector2.ZERO:
		# 還沒進場：先走進戰鬥區。遠程兵也不能在畫面外就開始後退，否則玩家永遠打不到
		goal.x = clampf(goal.x, arena.x + 160.0, arena.y - 160.0)
	var d: Vector2 = goal - global_position
	var mv: Vector2 = Vector2.ZERO
	if d.length() > (14.0 if engaged else 34.0):
		mv = d.normalized()
		if not engaged:
			mv *= 0.72
	var min_d: float = float(kit.get("min_dist", 0.0))
	if _in_arena and min_d > 0.0 and dist < min_d and not (engaged and float(_want["max"]) < min_d):
		mv.x = -signf(to.x) * 0.9      # 遠程兵被逼近就後退
	if bool(kit.get("sway", false)) and not engaged:
		mv.y += sin(_clock * 2.6 + float(get_instance_id() % 7)) * 0.8
	move_input = (mv + _separation()).limit_length(1.0)
	if mv == Vector2.ZERO and move_input.length() < 0.35:
		move_input = Vector2.ZERO
	# 行走時面向玩家，像在對峙；大幅移動才轉身
	if absf(move_input.x) > 0.6 and not engaged and signf(move_input.x) != signf(to.x) and dist > 260.0:
		set_facing(int(signf(move_input.x)))
	else:
		set_facing(int(signf(to.x)))

## 敵人之間互相讓開，才不會疊成一團。
func _separation() -> Vector2:
	var out: Vector2 = Vector2.ZERO
	for n in get_tree().get_nodes_in_group("enemies"):
		var e: Enemy25D = n as Enemy25D
		if e == null or e == self or not e.alive:
			continue
		var d: Vector2 = global_position - e.global_position
		d.y *= 2.2
		var r: float = 62.0 + body_radius + e.body_radius
		var l: float = d.length()
		if l < r:
			if l < 1.0:
				d = Vector2.RIGHT.rotated(float(get_instance_id() % 628) * 0.01)
				l = 1.0
			out += d / l * (1.0 - l / r) * 1.5
	return out

func _ready_to_hit(to: Vector2) -> bool:
	if _want["type"] == "melee" and not target.is_on_ground():
		return false
	return absf(to.x) < 1400.0

func _choose_attack(dist: float) -> Dictionary:
	var total: float = 0.0
	var pool: Array = []
	for a in kit["atk"]:
		if float(_cds.get(a["name"], 0.0)) > 0.0:
			continue
		if a.has("below") and hp > max_hp * float(a["below"]):
			continue
		if a["type"] == "summon" and get_tree().get_nodes_in_group("enemies").size() >= 5:
			continue
		if a["type"] == "ward" and ward_hits > 0:
			continue
		var w: float = float(a.get("w", 1))
		if dist < float(a["min"]) or dist > float(a["max"]):
			w *= 0.3      # 距離不合適的招式少選一點
		pool.append([a, w])
		total += w
	var r: float = randf() * total
	for p in pool:
		r -= float(p[1])
		if r <= 0.0:
			return p[0]
	return {}

# ---------------- 出手 ----------------
func _begin_attack(a: Dictionary) -> void:
	ai_state = AI.ATTACK
	AIManager.extend_token(self, 9.0)
	_atk = a
	_phase = "windup"
	_pt = 0.0
	_rep = 0
	_want = {}
	_want_t = 0.0
	move_input = Vector2.ZERO
	if target:
		set_facing(int(signf(target.global_position.x - global_position.x)) if target.global_position.x != global_position.x else facing)
	AudioManager.sfx("enemy_warn", 0.0 if is_boss else -3.0, 0.75 if is_boss else 1.0)
	if is_boss:
		Fx.label(Fx.parent_of(self), global_position, 330.0, String(a["name"]), Color(1.0, 0.66, 0.55), 46)
		temp_armor = true
	_attack_voice()
	_telegraph()

func _telegraph() -> void:
	var s: SkillData = _atk.get("s")
	match String(_atk["type"]):
		"melee":
			if bool(_atk.get("mark", false)):
				_mark(global_position, s, _windup())
		"charge":
			_aim_charge()
		"spin":
			_mark(global_position, s, _windup())

func _aim_charge() -> void:
	# 衝鋒：鎖定玩家當下的縱深，畫出整條路線
	_dir = int(signf(target.global_position.x - global_position.x)) if target else facing
	if _dir == 0:
		_dir = facing
	set_facing(_dir)
	var y: float = target.global_position.y if target else global_position.y
	_dest = Vector2(global_position.x, y)
	var far: float = float(_atk.get("dist", 1500.0))
	if arena != Vector2.ZERO:
		far = minf(far, (arena.y - global_position.x) if _dir > 0 else (global_position.x - arena.x))
	var lane: SkillData = SkillData.make({"reach": far, "back": 0.0, "depth": (_atk["s"] as SkillData).depth})
	_mark(Vector2(global_position.x, y), lane, _windup())

func _mark(pos: Vector2, s: SkillData, wait: float) -> void:
	var z: ZoneAttack = ZoneAttack.spawn(self, pos, s, wait, "none")
	z.mark_only = true
	_marks.append(z)

func _cancel_attack() -> void:
	if ai_state == AI.ATTACK:
		AIManager.release_token(self)
		ai_state = AI.MOVE
		_cooldown = 0.45
		_cds[_atk.get("name", "")] = float(_atk.get("cd", 1.5)) * 0.5
	if state_machine:
		state_machine.disable_hitbox()
	scripted_motion = false
	temp_armor = false
	for m in _marks:
		if is_instance_valid(m):
			m.queue_free()
	_marks.clear()
	_atk = {}
	_phase = ""

func _end_attack() -> void:
	AIManager.release_token(self)
	_cds[_atk["name"]] = float(_atk.get("cd", 1.5)) * cooldown_mult * randf_range(0.85, 1.2)
	ai_state = AI.MOVE
	_cooldown = randf_range(0.5, 1.0) * cooldown_mult
	scripted_motion = false
	temp_armor = false
	_marks.clear()
	_atk = {}
	_phase = ""

func _run_attack(delta: float) -> void:
	_pt += delta
	move_input = Vector2.ZERO
	match _phase:
		"windup":
			var kind_t: String = String(_atk["type"])
			if target and _pt < _windup() * 0.75 and kind_t != "charge":
				var dx: float = target.global_position.x - global_position.x
				if dx != 0.0:
					set_facing(int(signf(dx)))
				if bool(_atk.get("aim", false)):
					var dy: float = target.global_position.y - global_position.y
					move_input.y = clampf(dy / 40.0, -0.5, 0.5)      # 弓手拉弓時微調縱深
			elif kind_t == "charge":
				global_position.y = move_toward(global_position.y, _dest.y, 320.0 * delta)
			if _pt >= _windup():
				_phase = "act"
				_pt = 0.0
				_act_begin()
		"act":
			if _act_tick(delta):
				_phase = "recover"
				_pt = 0.0
				if state_machine:
					state_machine.disable_hitbox()
				scripted_motion = false
		"recover":
			if _pt >= float(_atk.get("recover", 0.30 if not is_boss else 0.55)):
				if _atk.has("then"):
					var nxt: Dictionary = (_atk["then"] as Dictionary).duplicate()
					var base_name: String = _atk["name"]
					_cds[base_name] = float(_atk.get("cd", 3.0)) * cooldown_mult
					nxt["name"] = nxt.get("name", base_name)
					_atk = nxt
					_phase = "windup"
					_pt = 0.0
					_rep = 0
					_telegraph()
				else:
					_end_attack()

func _act_begin() -> void:
	if not is_boss and _rep == 0 and randf() < 0.6:
		AudioManager.voice(self, kind + "_atk", 1.0)
	var s: SkillData = _atk.get("s")
	_hit.clear()
	_gap_t = 0.0
	if _atk.has("sfx"):
		AudioManager.sfx(String(_atk["sfx"]), 0.0, 0.75 if is_boss else 1.0)
	match String(_atk["type"]):
		"melee":
			ground_velocity.x = float(_atk.get("step", 0.0)) * float(facing)
			if state_machine:
				state_machine.enable_hitbox(s)
			AudioManager.sfx("enemy_swing", 0.0, 0.8 if is_boss else 1.0)
			_melee_fx(s)
		"shoot":
			_shoot(s)
		"pounce":
			_from = global_position
			_dest = target.global_position if target else global_position + Vector2(200.0 * float(facing), 0.0)
			var v: Vector2 = _dest - _from
			if v.length() > float(_atk.get("max", 600.0)):
				_dest = _from + v.normalized() * float(_atk.get("max", 600.0))
			if arena != Vector2.ZERO:
				_dest.x = clampf(_dest.x, arena.x + 60.0, arena.y - 60.0)
			scripted_motion = true
			if bool(_atk.get("mark", false)):
				_mark(_dest, s, float(_atk["air"]))
		"charge":
			_from = global_position
			scripted_motion = true
			temp_armor = true
		"cast":
			_cast(s)
		"lanes":
			_lanes(s)
		"spin":
			temp_armor = true
		"blink":
			_blink()
		"ward":
			_ward()
		"summon":
			_summon()

func _act_tick(delta: float) -> bool:
	var s: SkillData = _atk.get("s")
	match String(_atk["type"]):
		"melee":
			if _pt >= 0.20:
				_rep += 1
				if _rep < int(_atk.get("repeat", 1)):
					if _pt >= 0.20 + float(_atk.get("gap", 0.22)):
						_pt = 0.0
						if target and target.global_position.x != global_position.x:
							set_facing(int(signf(target.global_position.x - global_position.x)))
						_act_begin()
					else:
						_rep -= 1
						if state_machine:
							state_machine.disable_hitbox()
					return false
				return true
			return false
		"shoot":
			if _rep + 1 < int(_atk.get("repeat", 1)) and _pt >= float(_atk.get("gap", 0.3)):
				_rep += 1
				_pt = 0.0
				if target and bool(_atk.get("aim", false)):
					global_position.y = lerpf(global_position.y, target.global_position.y, 0.6)
				_shoot(s)
				return false
			return _pt >= 0.28 and _rep + 1 >= int(_atk.get("repeat", 1))
		"pounce":
			var air: float = float(_atk["air"])
			var u: float = clampf(_pt / air, 0.0, 1.0)
			global_position = _from.lerp(_dest, u)
			z_height = 4.0 * float(_atk["height"]) * u * (1.0 - u)
			_update_visuals()
			if not bool(_atk.get("slam", false)) and u > 0.35:
				_contact(s)
			if u >= 1.0:
				z_height = 0.0
				z_velocity = 0.0
				if bool(_atk.get("slam", false)):
					_hit.clear()
					_contact(s)
					Fx.ground_ring(Fx.parent_of(self), global_position, s.radius, Color(Fx.INK, 0.9), 0.4)
					Fx.burst(Fx.parent_of(self), "rock", global_position, 14.0, 7, Color(0.8, 0.8, 0.8), 320.0, 0.45, 0.2)
					AudioManager.sfx("quake", -3.0)
					CombatResolver.shake(s.shake)
				_rep += 1
				if _rep < int(_atk.get("repeat", 1)) and target:
					_pt = 0.0
					set_facing(int(signf(target.global_position.x - global_position.x)) if target.global_position.x != global_position.x else facing)
					_act_begin()
					return false
				return true
			return false
		"charge":
			var v: float = float(_atk["speed"])
			global_position.x += v * float(_dir) * delta
			_contact(s)
			if int(_clock * 60.0) % 5 == 0:
				Fx.ghost(self, Color(0.05, 0.04, 0.06, 0.35), 0.25)
			var wall: bool = arena != Vector2.ZERO and (global_position.x <= arena.x + 50.0 or global_position.x >= arena.y - 50.0)
			if wall or absf(global_position.x - _from.x) >= float(_atk.get("dist", 1500.0)):
				_rep += 1
				if _rep < int(_atk.get("repeat", 1)) and target:
					# 頭目連續衝鋒：掉頭換一條縱深再來
					_phase = "windup"
					_pt = _windup() * 0.35
					scripted_motion = false
					_marks.clear()
					_aim_charge()
					AudioManager.sfx("enemy_warn", 0.0, 0.75)
					return false
				return true
			return false
		"spin":
			_gap_t -= delta
			if target:
				var d: Vector2 = target.global_position - global_position
				move_input = d.normalized() * float(_atk["move"]) / walk_speed if d.length() > 30.0 else Vector2.ZERO
			if _gap_t <= 0.0:
				_gap_t = float(_atk["gap"])
				_hit.clear()
				_contact(s)
				Fx.slash(self, s.radius * 1.1, Color(0.55, 0.45, 0.35), {"tex": "crescent_full", "flat": 0.46, "fwd": 0.0, "h": 70.0, "life": 0.3})
				AudioManager.sfx("enemy_swing", -2.0, 0.9)
			return _pt >= float(_atk["dur"])
	return _pt >= 0.35

func _contact(s: SkillData) -> void:
	for t in CombatArea.targets(get_tree(), team, global_position, facing, z_height if z_height > 60.0 else 0.0, s):
		if _hit.has(t):
			continue
		_hit[t] = true
		CombatResolver.resolve_hit(self, t, s, 1 if t.global_position.x >= global_position.x else -1, -1.0, false)

func _melee_fx(s: SkillData) -> void:
	var c: Color = Color(0.45, 0.10, 0.09) if is_boss else Color(0.24, 0.20, 0.22)
	var p: Node = Fx.parent_of(self)
	match String(_atk.get("fx", "")):
		"slash":
			Fx.slash(self, s.reach * 1.1, c, {"invert": _rep % 2 == 1})
		"thrust":
			Fx.thrust(self, s.reach * 1.15, c)
		"push":
			Fx.sprite(p, "wave", global_position + Vector2(90.0 * float(facing), 0), {"h": 90.0, "color": c, "scale": Vector2(0.6, 0.75), "life": 0.22, "grow": 0.4, "flip": facing})
		"gale":
			for i in 4:
				Fx.sprite(p, "wave", global_position + Vector2((90.0 + 110.0 * float(i)) * float(facing), randf_range(-60, 60)), {"h": 90.0, "color": Color(0.85, 0.85, 0.88, 0.7), "scale": Vector2(0.8, 0.9), "life": 0.4, "grow": 0.6, "flip": facing, "vel": Vector2(700.0 * float(facing), 0)})
		"slam":
			var q: Vector2 = global_position + Vector2(s.offset * float(facing), 0.0)
			Fx.ground_ring(p, q, s.radius, Color(Fx.INK, 0.9), 0.4)
			Fx.burst(p, "rock", q, 14.0, 6, Color(0.8, 0.8, 0.8), 300.0, 0.45, 0.2)
			AudioManager.sfx("quake", -4.0)
			CombatResolver.shake(s.shake)
		"spin":
			Fx.slash(self, s.radius * 1.05, c, {"tex": "crescent_full", "flat": 0.46, "fwd": 0.0, "h": 70.0, "life": 0.3})
		"cleave":
			Fx.sprite(p, "stroke", global_position + Vector2(s.reach * 0.5 * float(facing), 0.0), {"h": 20.0, "color": Color(0.5, 0.05, 0.05, 0.95), "scale": Vector2(s.reach / 980.0, 0.85), "life": 0.45, "flip": facing})
			Fx.slash(self, 300.0, c, {"flat": 1.0, "rot": 0.3})
			AudioManager.sfx("quake", -2.0)
			CombatResolver.shake(s.shake)

func _shoot(s: SkillData) -> void:
	for o in _atk["shots"]:
		InkProjectile.spawn(self, s, o)

func _cast(s: SkillData) -> void:
	if target == null:
		return
	var n: int = int(_atk["n"])
	var pat: String = String(_atk["pattern"])
	for i in n:
		var pos: Vector2 = target.global_position
		var wait: float = float(_atk["delay"])
		if pat == "scatter" and i > 0:
			pos += Vector2(randf_range(-420, 420), randf_range(-150, 150))
		elif pat == "chase":
			wait += 0.34 * float(i)       # 一個接一個追著玩家落下
		if arena != Vector2.ZERO:
			pos.x = clampf(pos.x, arena.x + 40.0, arena.y - 40.0)
		var z: ZoneAttack = ZoneAttack.spawn(self, pos, s, wait, String(_atk["style"]))
		if pat == "chase" and i > 0:
			z.follow = target
			z.follow_time = wait - 0.62
	AudioManager.sfx("cast", -2.0)

## 把戰場縱深切成幾排，預告其中幾排會被大筆掃過，其餘是安全排。
func _lanes(s: SkillData) -> void:
	var rows: int = int(_atk["rows"])
	var idx: Array = range(rows)
	idx.shuffle()
	var h: float = (FloorPlane.BOTTOM - FloorPlane.TOP) / float(rows)
	var cx: float = (arena.x + arena.y) * 0.5 if arena != Vector2.ZERO else global_position.x
	for i in int(_atk["pick"]):
		ZoneAttack.spawn(self, Vector2(cx, FloorPlane.TOP + h * (float(idx[i]) + 0.5)), s, float(_atk["delay"]) + 0.12 * float(i), "stroke")
	AudioManager.sfx("cast")

func _blink() -> void:
	var p: Node = Fx.parent_of(self)
	Fx.splat(p, global_position, 80.0, Color(0.08, 0.05, 0.12, 0.95), 1.0, 0.4)
	AudioManager.sfx("blink", -2.0, 0.8)
	if target:
		if bool(_atk.get("behind", false)):
			global_position = target.global_position + Vector2(-120.0 * float(target.facing), 2.0)
		else:
			var side: float = signf(global_position.x - target.global_position.x)
			if side == 0.0:
				side = 1.0
			var d: float = float(_atk.get("dist", 500.0))
			var x: float = target.global_position.x + side * d
			if arena != Vector2.ZERO and (x < arena.x + 80.0 or x > arena.y - 80.0):
				x = target.global_position.x - side * d
			global_position = Vector2(x, FloorPlane.clamp_y(target.global_position.y + randf_range(-140, 140), 14.0))
		if arena != Vector2.ZERO:
			global_position.x = clampf(global_position.x, arena.x + 60.0, arena.y - 60.0)
		set_facing(int(signf(target.global_position.x - global_position.x)) if target.global_position.x != global_position.x else facing)
	Fx.splat(p, global_position, 80.0, Color(0.08, 0.05, 0.12, 0.95), 1.0, 0.4)

func _ward() -> void:
	var hits_n: int = int(_atk.get("hits", 3))
	ward_hits = hits_n
	var best: Enemy25D = null
	for n in get_tree().get_nodes_in_group("enemies"):
		var e: Enemy25D = n as Enemy25D
		if e and e != self and e.alive and e.ward_hits <= 0 and (best == null or e.global_position.distance_to(global_position) < best.global_position.distance_to(global_position)):
			best = e
	if best:
		best.ward_hits = hits_n
	AudioManager.sfx("gong", -6.0, 1.6)

func _summon() -> void:
	var st: Node = get_parent()
	if st and st.has_method("spawn_minions"):
		st.call("spawn_minions", String(_atk["kind"]), int(_atk["n"]), self)
	AudioManager.sfx("growl", 0.0, 0.7)

# ---------------- 防禦 ----------------
## 金鐘罩：抵消固定次數。盾兵：正面擋下一般攻擊，破防、擊倒技、背後攻擊才有效。
func try_block(attacker: Actor25D, s: SkillData, dir: int) -> bool:
	if ward_hits > 0 and s.kind != SkillData.Kind.ULTIMATE:
		ward_hits -= 1
		AudioManager.sfx("hit_armor", 0.0, 1.3)
		Fx.sprite(Fx.parent_of(self), "ring", global_position, {"h": 95.0, "color": Color(1.0, 0.82, 0.35), "scale": Vector2(0.45, 0.5), "life": 0.25, "grow": 0.3})
		if ward_hits == 0:
			Fx.burst(Fx.parent_of(self), "petal", global_position, 95.0, 10, Color(1.0, 0.82, 0.35), 420.0, 0.5, 0.4)
		return true
	if not bool(kit.get("guard", false)) or s.guard_break or s.kind != SkillData.Kind.NORMAL:
		return false
	if state_machine and state_machine.current_name() in ["Hurt", "Knockdown", "WakeUp"]:
		return false
	if _guard_down > 0.0 or dir == facing or is_striking():
		return false      # 從背後打，或他正在出手露出空隙
	guard_left -= 1
	if guard_left <= 0:
		guard_left = 5
		if state_machine:
			state_machine.transition_to("Hurt", {"duration": 0.9})
		_guard_down = 2.0
		AudioManager.sfx("hit_armor", 2.0, 0.7)
		Fx.label(Fx.parent_of(self), global_position, 250.0, "破防！", Color(1.0, 0.85, 0.45), 46)
		return true
	AudioManager.sfx("hit_armor", 0.0, 0.9)
	ground_velocity.x = 90.0 * float(dir)
	if attacker:
		attacker.apply_hitstop(50)
	Fx.sprite(Fx.parent_of(self), "glow", global_position + Vector2(48.0 * float(facing), 0.0), {"h": 85.0, "color": Color(1.0, 0.9, 0.7), "scale": Vector2(1.0, 1.0), "life": 0.12, "add": true})
	return true

func _on_hurt_voice(_amount: float, _s: SkillData, _by: Actor25D) -> void:
	if alive and hp > 0.0 and randf() < (0.35 if is_boss else 0.8):
		AudioManager.voice(self, kind + "_hurt", 1.4 if is_boss else 0.45)

## 頭目喊招式名（依能力表的順序對應語音檔），獸類頭目改成吼叫。
func _attack_voice() -> void:
	if not is_boss:
		return
	var i: int = 0
	for a in kit["atk"]:
		i += 1
		if a["name"] == _atk.get("name", ""):
			break
	if kind in ["boss_moquanwang", "boss_moyuanwang"]:
		AudioManager.voice(self, "boss_moquanwang_howl" if _atk.get("name", "") == "嚎叫" else kind + "_cry", 1.2, false, 1.0)
	else:
		AudioManager.voice(self, "%s_say_%d" % [kind, i], 1.2, true, 2.0)

func _on_died(_a: Actor25D) -> void:
	AudioManager.voice(self, kind + "_down", 9.0, true, 2.0 if is_boss else 0.0)
	_cancel_attack()
	AIManager.release_token(self)
	AudioManager.sfx("boss_die" if is_boss else "ink_die")
	remove_from_group("enemies")
	collision_layer = 0
	collision_mask = 0
	Fx.splat(Fx.parent_of(self), global_position, 70.0, Color(Fx.INK, 0.95), 1.0 if not is_boss else 2.2, 0.6)
	var tw: Tween = create_tween()
	tw.tween_interval(1.0)
	tw.tween_property(self, "modulate:a", 0.0, 0.4)
	tw.tween_callback(queue_free)

func _draw() -> void:
	if ward_hits > 0 and alive:
		var h: float = 100.0 * view_scale / 1.55
		var a: float = 0.55 + 0.2 * sin(_clock * 8.0)
		draw_set_transform(Vector2(0, -h - z_height), 0.0, Vector2(0.72, 1.0))
		draw_circle(Vector2.ZERO, 118.0 * view_scale / 1.55, Color(1.0, 0.82, 0.35, 0.16))
		draw_arc(Vector2.ZERO, 118.0 * view_scale / 1.55, 0.0, TAU, 40, Color(1.0, 0.82, 0.35, a), 5.0, true)

func _process(_d: float) -> void:
	queue_redraw()
