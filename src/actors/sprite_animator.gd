class_name SpriteAnimator
extends Sprite2D
## 用逐格 2D 圖播放角色動作（不需建模）。
## 走路與跑步各 8 格，依「實際走了多遠」換格，腳步才不會打滑。

const WARN_COLOR: Color = Color(1.75, 0.62, 0.5)
const FREEZE_COLOR: Color = Color(0.62, 0.92, 1.35)
const WALK_FRAMES: int = 8
## 這幾種人形的走路圖，跨步的格子多、收腿的格子少，把收腿那格停久一點才像在走路。
const SLOW_PASS: Array[String] = ["mozu", "mogong", "modun", "mofa", "moseng"]
const PASS_EDGES: Array[float] = [0.20, 0.40, 0.80, 1.01]
const HERO_WALK_STRIDE: float = 218.0      # 走完一個循環（左右各一步）前進的距離
const HERO_RUN_STRIDE: float = 430.0

@export var sprite_prefix: String = "qinglan"
@export var actor_path: NodePath = NodePath("../..")
var actor: Actor25D
static var _rim: ShaderMaterial           # 所有敵人共用一份描邊材質
var base_modulate: Color = Color.WHITE   # 角色固有色調（例如中段菁英的紅色）
var _t: float = 0.0
var _foot: float = -113.0               # 腳底到圖中心的距離（以 256 的圖計算）
var _dist: float = 0.0
var _last_pos: Vector2 = Vector2.INF
var _last_mode: String = ""
var _cache: Dictionary = {}

func _ready() -> void:
	actor = get_node_or_null(actor_path) as Actor25D
	centered = true
	if actor is Enemy25D:
		if _rim == null:
			_rim = ShaderMaterial.new()
			_rim.shader = load("res://src/shaders/ink_rim.gdshader")
		material = _rim
	_align_feet()

func set_prefix(p: String) -> void:
	sprite_prefix = p
	_cache.clear()
	_align_feet()

## 讓腳底踩在地面座標上。俠客圖貼齊底邊，墨軍與頭目的圖下方有留白。
func _align_feet() -> void:
	var blank: float = 12.0
	if sprite_prefix.begins_with("boss_"):
		blank = 10.0
	elif Fx.HERO_COLOR.has(sprite_prefix):
		blank = 1.0
	_foot = -128.0 + blank + 3.0
	offset = Vector2(0, _foot)

func _tex(pose: String) -> Texture2D:
	var key: String = sprite_prefix + "_" + pose
	if not _cache.has(key):
		var path: String = "res://assets/chars/%s.png" % key
		if not ResourceLoader.exists(path):
			path = "res://assets/chars/%s_idle.png" % sprite_prefix
		_cache[key] = load(path)
	return _cache[key]

## 往後退時倒著播，看起來就是後退而不是滑行。
func _cycle(mode: String, stride: float) -> String:
	if mode != _last_mode:
		_last_mode = mode
		_dist = 0.0
	var u: float = fposmod(_dist / stride, 1.0)
	if mode == "walk" and sprite_prefix in SLOW_PASS:
		var half: int = int(u * 2.0) % 2
		var v: float = fposmod(u * 2.0, 1.0)
		for i in 4:
			if v < PASS_EDGES[i]:
				return "walk%d" % (half * 4 + i + 1)
	return "%s%d" % [mode, int(u * float(WALK_FRAMES)) + 1]

func _track_distance() -> void:
	var p: Vector2 = actor.global_position
	if _last_pos != Vector2.INF:
		var d: Vector2 = p - _last_pos
		if d.length() < 120.0:      # 瞬移不算走路
			d.y *= 1.35             # 縱深方向的位移看起來比較短，補回來
			var back: bool = d.x * float(actor.facing) < -0.4 * absf(d.y) - 0.01
			_dist += d.length() * (-1.0 if back else 1.0)
	_last_pos = p

func _process(delta: float) -> void:
	if actor == null:
		return
	_t += delta
	_track_distance()
	var sm: StateMachine = actor.state_machine
	var st: String = sm.current_name() if sm else "Idle"
	var pose: String = "idle"
	var is_enemy: bool = actor is Enemy25D
	var k: float = actor.view_scale / 1.55
	match st:
		"Move":
			var stride: float = HERO_WALK_STRIDE * k
			if is_enemy:
				stride = float((actor as Enemy25D).kit.get("stride", 190.0)) * k
			pose = _cycle("walk", stride)
		"Run":
			pose = _cycle("walk", 260.0) if is_enemy else _cycle("run", HERO_RUN_STRIDE * k)
		"Jump", "Skill", "Ultimate":
			pose = sm.current.call("pose") if sm.current.has_method("pose") else "jump"
		"AttackCombo":
			var idx: int = (sm.current as AttackComboState).index if sm.current is AttackComboState else 0
			var total: int = maxi(1, sm.combo_chain.size())
			# 圖有四張出招姿勢：最後一段固定用收尾那張，其餘輪流
			pose = "atk4" if idx == total - 1 else "atk%d" % (idx % 3 + 1)
		"GrabThrow":
			pose = "atk2"
		"Hurt":
			pose = "hurt"
		"Knockdown":
			pose = "down" if actor.is_on_ground() else "hurt"
		"WakeUp":
			pose = "down" if actor.is_on_ground() else "idle"
	var tint: Color = base_modulate
	var lean: float = 0.0
	var foe: Enemy25D = actor as Enemy25D
	if foe and foe.alive and st in ["Idle", "Move", "Run"]:
		# 敵人出手：先後仰泛紅預警，再換成攻擊圖
		if foe.is_striking():
			pose = "atk3"
			_last_mode = ""
		elif foe.is_winding_up():
			pose = "idle"
			var w: float = foe.windup_ratio()
			tint = base_modulate.lerp(WARN_COLOR, 0.35 + 0.65 * w)
			lean = -0.16 * w * float(actor.facing)
	if actor.frozen_by_item:
		tint = FREEZE_COLOR
	texture = _tex(pose)
	flip_h = actor.facing < 0
	rotation = lean
	# 圖可以是 256 以上的任何正方形，換算成同樣的大小與腳底位置
	var px: float = float(texture.get_height()) / 256.0
	offset = Vector2(0, _foot * px)
	scale = Vector2.ONE / px * actor.view_scale * FloorPlane.view_scale(actor.global_position.y)
	modulate = Color(1.6, 1.6, 1.6) if actor.hitstop_left > 0.0 else tint
	# 無敵時間閃爍，讓玩家知道現在可以反擊或脫身
	if actor.invulnerable and not is_enemy and actor.alive and not (st in ["Ultimate", "Skill"]) and fmod(_t, 0.12) < 0.05:
		modulate.a = 0.55
