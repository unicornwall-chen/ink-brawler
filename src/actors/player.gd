class_name Player25D
extends Actor25D
## 玩家角色：鍵盤／觸控輸入送進狀態機，並保存連擊招式資料。

@export var player_index: int = 0
@export var use_keyboard: bool = true

signal charge_denied(action: StringName)     # 氣力或墨意不足時按了絕技、奧義

const QI_REGEN: float = 2.5
const DOUBLE_TAP_WINDOW: float = 0.28

var hero_id: String = "qinglan"
var downed: bool = false
## 目前搖桿（或外部程式）按住的方向。出招、受擊後不必重推就會接著走。
var _held: Vector2 = Vector2.ZERO
var _held_run: bool = false
var _kb_run: bool = false
var _last_tap_dir: int = 0
var _since_tap: float = 10.0
var _wish: Vector2 = Vector2.ZERO        # 玩家目前想往哪走（出招中也會更新）
var grab_cooldown: float = 0.0
var dash_cooldown: float = 0.0

func _ready() -> void:
	super._ready()
	team = Team.PLAYER
	add_to_group("actors")
	add_to_group("players")
	landed.connect(func(_impact: float) -> void: AudioManager.sfx("land"))
	damaged.connect(_on_hurt)
	died.connect(func(_a: Actor25D) -> void: AudioManager.voice(self, hero_id + "_down", 2.0, true))
	setup_hero(hero_id)

## 受擊後短暫無敵。平面戰場會被四面包圍，沒有這段空檔會被連到死。
func _on_hurt(_amount: float, _s: SkillData, _by: Actor25D) -> void:
	if alive and hp > 0.0:
		set_invuln(&"hurt", true, 0.6)
		add_ult(6.0)
		AudioManager.voice(self, hero_id + "_hurt", 0.5, true)

## 換上某位俠客的整套招式。
func setup_hero(id: String) -> void:
	hero_id = id
	if state_machine:
		state_machine.combo_chain = HeroKit.combo(id)
		state_machine.air_data = HeroKit.air(id)
		state_machine.grab_data = HeroKit.grab(id)

func held_direction() -> Vector2:
	return _wish

# ---------------- 墨影：格擋與反擊 ----------------
var counter_stance: bool = false
var counter_hit: bool = false

## 傘舞架式擋下任何方向；平常站定不動時，墨影會用傘擋住正面攻擊（仍受一成傷害）。
func try_block(attacker: Actor25D, s: SkillData, dir: int) -> bool:
	if counter_stance:
		counter_hit = true
		_reflect_nearby()
		AudioManager.sfx("umbrella", 2.0, 1.2)
		return true
	if hero_id != "moying" or state_machine == null or state_machine.current_name() != "Idle" or not is_on_ground():
		return false
	if dir == facing or s.guard_break:
		return false      # 從背後來，或是破防招式
	hp = maxf(1.0, hp - s.damage() * (attacker.damage_scale if attacker else 1.0) * 0.1)
	add_qi(6.0)
	apply_hitstop(60)
	ground_velocity.x = 160.0 * float(dir)
	AudioManager.sfx("umbrella")
	Fx.sprite(Fx.parent_of(self), "wave", global_position + Vector2(56.0 * float(facing), 0.0), {"h": 95.0, "color": Fx.HERO_COLOR["moying"], "scale": Vector2(0.5, 0.6), "life": 0.2, "flip": facing})
	_reflect_nearby()
	return true

func _reflect_nearby() -> void:
	for n in get_tree().get_nodes_in_group("projectiles"):
		var p: InkProjectile = n as InkProjectile
		if p and p.team != team and p.global_position.distance_to(global_position) < 150.0:
			p.reflect(self)

func _physics_process(delta: float) -> void:
	grab_cooldown = maxf(0.0, grab_cooldown - delta)
	dash_cooldown = maxf(0.0, dash_cooldown - delta)
	if alive:
		add_qi(QI_REGEN * delta)
	if use_keyboard:
		_read_input(delta)
	super._physics_process(delta)

func _read_input(delta: float) -> void:
	var v: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	_update_keyboard_run(v, delta)
	if not alive:
		move_input = Vector2.ZERO
		return
	if v.length() > 0.01:
		_apply_move(v, _kb_run)
	else:
		_apply_move(_held, _held_run)
	for a in [&"attack", &"jump", &"skill", &"item", &"ultimate", &"dash"]:
		if Input.is_action_just_pressed(a):
			press_action(a)
	if Input.is_action_just_pressed("item_next"):
		select_next()

## 鍵盤：同方向快按兩下，或按住 Shift 奔跑。
func _update_keyboard_run(v: Vector2, delta: float) -> void:
	_since_tap += delta
	var tap: int = 0
	if Input.is_action_just_pressed("move_right"):
		tap = 1
	elif Input.is_action_just_pressed("move_left"):
		tap = -1
	if tap != 0:
		if tap == _last_tap_dir and _since_tap <= DOUBLE_TAP_WINDOW:
			_kb_run = true
		_last_tap_dir = tap
		_since_tap = 0.0
	if Input.is_physical_key_pressed(KEY_SHIFT) and v.length() > 0.1:
		_kb_run = true
	elif v.length() <= 0.1:
		_kb_run = false

## 觸控搖桿走這裡；只記住方向，實際移動由 _apply_move 依狀態決定。
func set_move_vector(v: Vector2, running: bool = false) -> void:
	_held = v
	_held_run = running
	if alive:
		_apply_move(v, running)

func _apply_move(v: Vector2, running: bool) -> void:
	_wish = v
	if _can_move():
		move_input = v
		is_running = running and v.length() > 0.1
	else:
		move_input = Vector2.ZERO

func _can_move() -> bool:
	if state_machine == null:
		return true
	return state_machine.current_name() in ["Idle", "Move", "Run", "Jump"]

func press_action(action: StringName) -> void:
	if not alive:
		return
	if action == &"item":
		use_treasure()
		return
	if action == &"dash":
		try_dash()
		return
	if state_machine:
		var st: String = state_machine.current_name()
		# 充能夠了就能隨時放：奧義可以打斷出招、跳躍和受擊；絕技可以打斷普攻
		if action == &"ultimate" and ult >= 100.0 and st in ["AttackCombo", "Hurt", "Jump", "Skill", "GrabThrow"]:
			state_machine.transition_to("Ultimate")
			return
		if action == &"skill" and st == "AttackCombo" and qi >= HeroKit.skill_cost(hero_id):
			state_machine.transition_to("Skill")
			return
		state_machine.input_action(action)

## 衝刺：站著、走跑、普攻途中都能用；空中、受擊、倒地不行。
func try_dash() -> bool:
	if state_machine == null or dash_cooldown > 0.0 or not is_on_ground():
		return false
	if not state_machine.current_name() in ["Idle", "Move", "Run", "AttackCombo"]:
		return false
	state_machine.transition_to("Dash")
	return true

# ---------------- 行囊 ----------------
const BAG_SIZE: int = 4
var treasures: Array = []          # 行囊裡的道具（法寶、補血、兵器）
var bag_index: int = 0             # 目前選中的那一格

func selected_item() -> ItemData:
	if treasures.is_empty():
		return null
	bag_index = clampi(bag_index, 0, treasures.size() - 1)
	return treasures[bag_index]

func select_item(i: int) -> void:
	if i >= 0 and i < treasures.size():
		bag_index = i

func select_next() -> void:
	if treasures.size() > 1:
		bag_index = (bag_index + 1) % treasures.size()
		AudioManager.sfx("ui_move")

func use_treasure() -> void:
	var item: ItemData = selected_item()
	if item == null:
		return
	if item.kind == ItemData.Kind.HEAL and hp >= max_hp:
		Fx.label(Fx.parent_of(self), global_position, 280.0, "氣血已滿", Color(0.75, 0.95, 0.75), 40)
		AudioManager.sfx("deny")
		return
	treasures.remove_at(bag_index)
	bag_index = clampi(bag_index, 0, maxi(0, treasures.size() - 1))
	item.apply_active(self)

# ---------------- 限次兵器（重劍、雷火符）----------------
var weapon_id: String = ""
var weapon_uses: int = 0
var weapon_bonus: float = 1.0
var _swing_id: String = ""
var _swing_until: int = 0
var _swing_base: float = -1.0

func equip_weapon(id: String, uses: int, bonus: float) -> void:
	weapon_id = id
	weapon_uses = uses
	weapon_bonus = bonus

## 每揮一下普攻扣一次；這一下的傷害（含射出去的符、暗器）都會加成。
func begin_swing() -> void:
	end_swing()
	if weapon_uses <= 0:
		return
	weapon_uses -= 1
	_swing_base = damage_scale
	damage_scale *= weapon_bonus
	_swing_id = weapon_id
	_swing_until = Time.get_ticks_msec() + 900
	if weapon_uses == 0:
		weapon_id = ""

func end_swing() -> void:
	if _swing_base >= 0.0:
		damage_scale = _swing_base
		_swing_base = -1.0

func swing_weapon() -> String:
	return _swing_id if Time.get_ticks_msec() < _swing_until else ""
