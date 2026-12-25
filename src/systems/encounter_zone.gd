class_name EncounterZone
extends Area2D
## 鎖屏推進與波次系統。玩家進入後鎖定鏡頭左右界，依序生成波次，全清後解鎖並顯示「前進！GO」。

signal camera_locked(left: int, right: int)
signal camera_unlocked()
signal wave_started(index: int)
signal zone_cleared(zone: EncounterZone)
signal go_arrow_requested()

enum SpawnSide { LEFT, RIGHT, SKY, DOOR, BOSS }

class Wave:
	var scene: PackedScene
	var count: int
	var side: SpawnSide
	func _init(s: PackedScene, c: int, sd: SpawnSide) -> void:
		scene = s
		count = c
		side = sd

@export var camera_path: NodePath
@export var lock_left: int = 0
@export var lock_right: int = 1280
@export var enemy_scene: PackedScene
@export var spawn_parent_path: NodePath
@export var is_boss_zone: bool = false
@export var boss_scene: PackedScene

var waves: Array[Wave] = []
var current_wave: int = -1
var active: bool = false
var cleared: bool = false
var _alive_in_wave: Array[Enemy25D] = []
var _boss_queued: bool = false
var current_side: SpawnSide = SpawnSide.RIGHT
var _saved_limits: Vector2i = Vector2i(-10000000, 10000000)

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func add_wave(scene: PackedScene, count: int, side: SpawnSide) -> void:
	waves.append(Wave.new(scene, count, side))

func _on_body_entered(body: Node) -> void:
	if cleared or active or not (body is Player25D):
		return
	start()

func start() -> void:
	active = true
	var cam: MultiplayerCamera = get_node_or_null(camera_path) as MultiplayerCamera
	if cam:
		_saved_limits = Vector2i(cam.lock_left, cam.lock_right)
		cam.lock_left = lock_left
		cam.lock_right = lock_right
	camera_locked.emit(lock_left, lock_right)
	if is_boss_zone and boss_scene and not _boss_queued:
		_boss_queued = true
		add_wave(boss_scene, 1, SpawnSide.BOSS)
	_next_wave()

func _next_wave() -> void:
	current_wave += 1
	if current_wave >= waves.size():
		_clear()
		return
	var w: Wave = waves[current_wave]
	current_side = w.side
	wave_started.emit(current_wave)
	var scene: PackedScene = w.scene if w.scene else enemy_scene
	if scene == null:
		_next_wave()
		return
	var parent: Node = get_node_or_null(spawn_parent_path) if spawn_parent_path != NodePath() else get_parent()
	var count: int = AIManager.scaled_enemy_count(w.count)
	_alive_in_wave.clear()
	for i in count:
		var e: Enemy25D = scene.instantiate() as Enemy25D
		e.arena = Vector2(lock_left, lock_right)
		parent.add_child.call_deferred(e)
		e.global_position = _spawn_point(w.side, i, count)
		match w.side:
			SpawnSide.SKY:
				e.setup_entry(Enemy25D.Entry.FROM_SKY, e.global_position)
			SpawnSide.DOOR:
				e.setup_entry(Enemy25D.Entry.BREAK_DOOR, e.global_position)
				if FloorPlane.enabled:
					Fx.splat(parent, e.global_position, 60.0, Color(0.08, 0.06, 0.09, 0.95), 1.2, 0.5)
			_:
				e.setup_entry(Enemy25D.Entry.WALK_IN, e.global_position)
		if w.side == SpawnSide.BOSS:
			e.is_boss = true
		_alive_in_wave.append(e)

func _view_bounds() -> Vector2:
	var cam: MultiplayerCamera = get_node_or_null(camera_path) as MultiplayerCamera
	if cam:
		return cam.view_bounds(float(lock_left), float(lock_right))
	return Vector2(lock_left, lock_right)

## 同一波敵人分散在不同縱深進場，一開始就是一個面。
func _spawn_point(side: SpawnSide, i: int, count: int) -> Vector2:
	var y: float = global_position.y + randf_range(-60.0, 60.0)
	if FloorPlane.enabled:
		var u: float = (float(i) + 0.5) / float(maxi(1, count))
		y = FloorPlane.clamp_y(lerpf(FloorPlane.TOP, FloorPlane.BOTTOM, u) + randf_range(-22.0, 22.0), 24.0)
	match side:
		SpawnSide.LEFT:
			return Vector2(_view_bounds().x - 80.0 - float(i % 2) * 70.0, y)
		SpawnSide.RIGHT:
			return Vector2(_view_bounds().y + 80.0 + float(i % 2) * 70.0, y)
		SpawnSide.BOSS:
			return Vector2(float(lock_right) - 260.0, 870.0 if FloorPlane.enabled else y)
		SpawnSide.SKY:
			return Vector2(randf_range(float(lock_left) + 240.0, float(lock_right) - 240.0), y)
		_:
			# 破門：從後方（畫面上緣）左右兩處衝出來
			var x: float = lerpf(float(lock_left) + 420.0, float(lock_right) - 420.0, float(i % 2))
			return Vector2(x + randf_range(-60.0, 60.0), (FloorPlane.TOP + 14.0 + 26.0 * float(i / 2)) if FloorPlane.enabled else y)

func _physics_process(_delta: float) -> void:
	if not active:
		return
	_alive_in_wave = _alive_in_wave.filter(func(e: Enemy25D) -> bool: return is_instance_valid(e) and e.alive)
	if _alive_in_wave.is_empty():
		_next_wave()

func _clear() -> void:
	active = false
	cleared = true
	var cam: MultiplayerCamera = get_node_or_null(camera_path) as MultiplayerCamera
	if cam:
		cam.lock_right = _saved_limits.y
	camera_unlocked.emit()
	go_arrow_requested.emit()
	zone_cleared.emit(self)
