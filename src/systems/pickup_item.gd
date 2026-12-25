class_name PickupItem
extends Area2D
## 場上道具。從可破壞物件或菁英敵人身上以拋物線彈出（用 z_height 表現），落地後碰到就拾取。

signal picked_up(item: ItemData, player: Player25D)

const GLYPHS: Dictionary = {ItemData.Treasure.INVINCIBLE: "護", ItemData.Treasure.HASTE: "疾", ItemData.Treasure.FREEZE_ALL: "冰"}

@export var data: ItemData
var z_height: float = 0.0
var z_velocity: float = 0.0
var ground_velocity: Vector2 = Vector2.ZERO
var landed: bool = false
var lifetime: float = 30.0
var _t: float = 0.0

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
	else:
		for b in get_overlapping_bodies():
			if _try_pick(b as Player25D):
				return
	queue_redraw()

func _try_pick(p: Player25D) -> bool:
	if p == null or data == null or not p.alive or not data.apply_pickup(p):
		return false
	AudioManager.sfx("pickup")
	picked_up.emit(data, p)
	queue_free()
	return true

func _draw() -> void:
	var y: float = -34.0 - z_height - (4.0 * sin(_t * 3.0) if landed else 0.0)
	var a: float = 1.0 if lifetime > 5.0 else 0.55 + 0.45 * sin(_t * 12.0)
	draw_circle(Vector2(0, 0), 24.0, Color(0, 0, 0, 0.22 * a))
	draw_circle(Vector2(0, y), 46.0, Color(0.92, 0.78, 0.36, (0.20 + 0.10 * sin(_t * 4.0)) * a))
	draw_circle(Vector2(0, y), 34.0, Color(0.10, 0.10, 0.13, 0.95 * a))
	draw_arc(Vector2(0, y), 33.0, 0.0, TAU, 40, Color(0.92, 0.78, 0.42, a), 3.5, true)
	var g: String = GLYPHS.get(data.treasure, "") if data else ""
	if g != "":
		draw_string(UiKit.font(), Vector2(-20, y + 15), g, HORIZONTAL_ALIGNMENT_CENTER, 40, 38, Color(0.98, 0.93, 0.80, a))
