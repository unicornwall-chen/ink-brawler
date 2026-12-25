class_name BossHealthBar
extends Control
## 關底 BOSS 多層疊色血條 + 霸體護盾條 + 紅光大招預警。

signal ultimate_warning(active: bool)

@export var boss_path: NodePath
@export var layer_count: int = 3
@export var layer_colors: Array[Color] = [Color(0.75, 0.12, 0.12), Color(0.9, 0.5, 0.1), Color(0.85, 0.8, 0.2)]

var boss: Actor25D
var shield: float = 0.0
var max_shield: float = 100.0
var warning: bool = false
var boss_name: String = ""
var _warn_t: float = 0.0

func _ready() -> void:
	boss = get_node_or_null(boss_path) as Actor25D

func set_shield(v: float, max_v: float) -> void:
	shield = v
	max_shield = maxf(max_v, 1.0)
	if boss:
		boss.super_armor = shield > 0.0
	queue_redraw()

func set_warning(on: bool) -> void:
	warning = on
	ultimate_warning.emit(on)
	queue_redraw()

func _process(delta: float) -> void:
	if warning:
		_warn_t += delta
		queue_redraw()
	elif boss:
		queue_redraw()

func _draw() -> void:
	if boss == null:
		return
	var w: float = size.x
	var h: float = 18.0
	var ratio: float = clampf(boss.hp / maxf(boss.max_hp, 1.0), 0.0, 1.0)
	var per_layer: float = 1.0 / float(layer_count)
	var layer: int = clampi(int(ceil(ratio / per_layer)) - 1, 0, layer_count - 1)
	var within: float = (ratio - float(layer) * per_layer) / per_layer if ratio > 0.0 else 0.0
	if boss_name != "":
		draw_string_outline(UiKit.font(), Vector2(0, -12), boss_name, HORIZONTAL_ALIGNMENT_CENTER, w, 38, 8, Color(0.05, 0.05, 0.07, 0.95))
		draw_string(UiKit.font(), Vector2(0, -12), boss_name, HORIZONTAL_ALIGNMENT_CENTER, w, 38, Color(0.98, 0.94, 0.82))
	draw_rect(Rect2(0, 0, w, h), Color(0.08, 0.08, 0.08, 0.8))
	if layer > 0:
		draw_rect(Rect2(0, 0, w, h), layer_colors[(layer - 1) % layer_colors.size()])
	draw_rect(Rect2(0, 0, w * within, h), layer_colors[layer % layer_colors.size()])
	# 霸體護盾條
	draw_rect(Rect2(0, h + 4, w, 8), Color(0.1, 0.1, 0.1, 0.7))
	draw_rect(Rect2(0, h + 4, w * clampf(shield / max_shield, 0.0, 1.0), 8), Color(0.95, 0.82, 0.35))
	if warning:
		var a: float = 0.35 + 0.35 * sin(_warn_t * 14.0)
		draw_rect(Rect2(-6, -6, w + 12, h + 26), Color(1.0, 0.1, 0.05, a), false, 4.0)
