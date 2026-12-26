class_name PickupItem
extends Area2D
## 場上道具。從可破壞物件或菁英敵人身上以拋物線彈出（用 z_height 表現），走到旁邊就會撿起。

signal picked_up(item: ItemData, player: Player25D)

const PICK_RADIUS: float = 92.0
const MAGNET_RADIUS: float = 210.0

@export var data: ItemData
var z_height: float = 0.0
var z_velocity: float = 0.0
var ground_velocity: Vector2 = Vector2.ZERO
var landed: bool = false
var lifetime: float = 30.0
var _t: float = 0.0
var _full_told: float = -10.0

static func create(item: ItemData) -> PickupItem:
	var p := PickupItem.new()
	p.data = item
	p.collision_layer = 0
	p.collision_mask = 2
	var c := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = Vector2(90, 60)
	c.shape = s
	p.add_child(c)
	return p

func launch(from: Vector2, impulse_z: float = 380.0) -> void:
	global_position = from
	z_height = 10.0
	z_velocity = impulse_z
	ground_velocity = Vector2(randf_range(-120.0, 120.0), randf_range(-30.0, 30.0))

func _physics_process(delta: float) -> void:
	_t += delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
		return
	if not landed:
		z_velocity -= 1400.0 * delta
		z_height += z_velocity * delta
		global_position += ground_velocity * delta
		if z_height <= 0.0:
			z_height = 0.0
			if z_velocity < -150.0:
				z_velocity = -z_velocity * 0.35
			else:
				z_velocity = 0.0
				ground_velocity = Vector2.ZERO
				landed = true
	# 走到旁邊就撿：靠近時道具會自己飛過來，不用踩準，也不用等它停穩
	if _t > 0.25:
		for n in get_tree().get_nodes_in_group("players"):
			var p: Player25D = n as Player25D
			if p == null or not p.alive:
				continue
			var d: Vector2 = p.global_position - global_position
			d.y *= 1.6
			if d.length() < PICK_RADIUS:
				if _try_pick(p):
					return
			elif d.length() < MAGNET_RADIUS and landed and _can_take(p):
				global_position = global_position.move_toward(p.global_position, 520.0 * delta)
	queue_redraw()

func _can_take(p: Player25D) -> bool:
	if data == null:
		return false
	return p.treasures.size() < Player25D.BAG_SIZE or data.kind == ItemData.Kind.WEAPON or (data.kind == ItemData.Kind.HEAL and p.hp < p.max_hp)

func _try_pick(p: Player25D) -> bool:
	if not _can_take(p):
		if _t - _full_told > 1.5:
			_full_told = _t
			Fx.label(Fx.parent_of(p), p.global_position, 280.0, "行囊已滿，先用掉一件", Color(1.0, 0.85, 0.6), 38)
		return false
	if not data.apply_pickup(p):
		return false
	AudioManager.sfx("pickup")
	Fx.label(Fx.parent_of(p), p.global_position, 280.0, "撿到 " + data.item_name, Color(1.0, 0.92, 0.6), 44)
	picked_up.emit(data, p)
	queue_free()
	return true

func _draw() -> void:
	var y: float = -34.0 - z_height - (4.0 * sin(_t * 3.0) if landed else 0.0)
	var a: float = 1.0 if lifetime > 5.0 else 0.55 + 0.45 * sin(_t * 12.0)
	draw_circle(Vector2(0, 0), 24.0, Color(0, 0, 0, 0.22 * a))
	draw_circle(Vector2(0, y), 46.0, Color(0.92, 0.78, 0.36, (0.20 + 0.10 * sin(_t * 4.0)) * a))
	var tex: Texture2D = icon_of(data)
	if tex:
		draw_texture_rect(tex, Rect2(-46, y - 50, 92, 92), false, Color(1, 1, 1, a))

## 道具圖：assets/items/ 裡和資源同名的圖。
static var _icons: Dictionary = {}      # 要留著引用，畫完圖才不會被釋放
static func icon_of(item: ItemData) -> Texture2D:
	if item == null:
		return null
	var path: String = "res://assets/items/%s.png" % item.resource_path.get_file().get_basename()
	if not _icons.has(path):
		_icons[path] = load(path) if ResourceLoader.exists(path) else null
	return _icons[path]
