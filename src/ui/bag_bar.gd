class_name BagBar
extends Control
## 行囊列：點一下選哪一件，再按道具鍵使用。金框是目前選中的。

const CELL: float = 112.0
const GAP: float = 10.0

var player: Player25D
var badge: Node2D
var _key: String = "-"

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in Player25D.BAG_SIZE:
		var b := TouchScreenButton.new()
		var s := RectangleShape2D.new()
		s.size = Vector2(CELL + GAP, CELL + GAP)
		b.shape = s
		b.shape_centered = false
		b.name = "Slot%d" % i
		b.position = _cell(i) + Vector2.ONE * CELL * 0.5
		b.pressed.connect(tap.bind(i))
		add_child(b)
	get_viewport().size_changed.connect(_layout)
	SafeArea.changed.connect(_layout)
	size = Vector2(CELL * 4.0 + GAP * 3.0, CELL)
	_layout()

func _layout() -> void:
	var vp: Vector2 = get_viewport().get_visible_rect().size
	position = vp + Vector2(-size.x - 36.0 - maxf(0.0, SafeArea.right - 10.0), -828.0 - maxf(0.0, SafeArea.bottom - 20.0))

## 靠右排，第一件在最左邊。
func _cell(i: int) -> Vector2:
	return Vector2(float(i) * (CELL + GAP), 0.0)

func tap(i: int) -> void:
	if player == null or i >= player.treasures.size():
		return
	player.select_item(i)
	AudioManager.sfx("ui_move")
	Input.vibrate_handheld(12)

func _process(_d: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	var k: String = str(player.bag_index)
	for t in player.treasures:
		k += (t as ItemData).id()
	if k != _key:
		_key = k
		queue_redraw()

func _draw() -> void:
	if player == null or player.treasures.is_empty():
		return
	var sel: ItemData = player.selected_item()
	for i in player.treasures.size():
		var r := Rect2(_cell(i), Vector2(CELL, CELL))
		var on: bool = i == player.bag_index
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.11, 0.11, 0.14, 0.86 if on else 0.62)
		sb.set_corner_radius_all(16)
		sb.set_border_width_all(6 if on else 2)
		sb.border_color = Color(0.96, 0.78, 0.32) if on else Color(0.92, 0.88, 0.78, 0.6)
		draw_style_box(sb, r)
		draw_texture_rect(PickupItem.icon_of(player.treasures[i]), r.grow(-10.0), false, Color.WHITE if on else Color(1, 1, 1, 0.8))
	var f: Font = get_theme_default_font()
	var p := Vector2(0.0, CELL + 35.0)
	draw_string_outline(f, p, sel.short_text(), HORIZONTAL_ALIGNMENT_LEFT, -1, 32, 9, Color(0.05, 0.05, 0.07, 0.95))
	draw_string(f, p, sel.short_text(), HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color(0.99, 0.94, 0.80))
