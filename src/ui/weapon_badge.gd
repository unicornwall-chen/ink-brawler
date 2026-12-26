class_name WeaponBadge
extends Node2D
## 裝上重劍或雷火符時，普攻鍵左上角顯示圖示和剩幾擊。

var player: Player25D
var _key: String = ""

func _process(_d: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	var k: String = "%s%d" % [player.weapon_id, player.weapon_uses]
	if k != _key:
		_key = k
		queue_redraw()

func _draw() -> void:
	if player == null or player.weapon_uses <= 0 or player.weapon_id == "":
		return
	var c := Vector2(48, 48)
	draw_circle(c, 46.0, Color(0.96, 0.78, 0.32))
	draw_circle(c, 41.0, Color(0.11, 0.11, 0.14))
	draw_texture_rect(PickupItem.icon_of(load("res://src/resources/items/%s.tres" % player.weapon_id)), Rect2(c - Vector2(34, 34), Vector2(68, 68)), false)
	var f: Font = ThemeDB.get_project_theme().default_font if ThemeDB.get_project_theme() and ThemeDB.get_project_theme().default_font else ThemeDB.fallback_font
	draw_string_outline(f, c + Vector2(22, 44), str(player.weapon_uses), HORIZONTAL_ALIGNMENT_LEFT, -1, 44, 10, Color(0.05, 0.05, 0.07))
	draw_string(f, c + Vector2(22, 44), str(player.weapon_uses), HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color(1.0, 0.92, 0.6))
