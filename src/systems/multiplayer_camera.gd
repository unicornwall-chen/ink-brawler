class_name MultiplayerCamera
extends Camera2D
## 多人共鬥攝影機：追蹤所有存活玩家的平均 X，並把玩家限制在戰鬥區與畫面內。
## 鏡頭震動用 offset，不受局部頓幀影響。
## 左右界由 lock_left / lock_right 控制（不用內建 limit），螢幕比戰鬥區寬時會自動置中。

@export var follow_speed: float = 6.0
@export var edge_margin: float = 48.0
@export var look_ahead: float = 80.0
## 戰鬥區右側可多捲動的距離。右下角有觸控按鈕，多捲一段才不會讓打鬥被按鈕蓋住。
@export var overscroll_right: float = 420.0

var lock_left: int = 0
var lock_right: int = 1280
var _shake: float = 0.0
var _shake_decay: float = 40.0

func _ready() -> void:
	CombatResolver.camera_shake_callback = shake
	make_current()
	_fit_height()
	get_viewport().size_changed.connect(_fit_height)

## 平板、摺疊機的畫面比較高：把戰場放大到剛好鋪滿上下，不留空白。
func _fit_height() -> void:
	var k: float = maxf(1.0, get_viewport_rect().size.y / 1080.0)
	zoom = Vector2(k, k)

func _process(delta: float) -> void:
	var players: Array[Player25D] = _alive_players()
	var half_w: float = get_viewport_rect().size.x * 0.5 / zoom.x
	if not players.is_empty():
		var sum: float = 0.0
		for p in players:
			sum += p.global_position.x
		var target_x: float = _clamp_x(sum / float(players.size()) + look_ahead, half_w)
		global_position.x = lerpf(global_position.x, target_x, 1.0 - exp(-follow_speed * delta))
		_clamp_players(players, half_w)
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - _shake_decay * delta)
		offset = Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake))
	else:
		offset = Vector2.ZERO

func _clamp_x(x: float, half_w: float) -> float:
	var lo: float = float(lock_left) + half_w
	var hi: float = float(lock_right) + overscroll_right - half_w
	if lo > hi:
		return (lo + hi) * 0.5
	return clampf(x, lo, hi)

## 鎖定區間內鏡頭可能照到的最左、最右位置；敵人要從這之外進場。
func view_bounds(left: float, right: float) -> Vector2:
	var spare: float = maxf(0.0, (get_viewport_rect().size.x / zoom.x - (right + overscroll_right - left)) * 0.5)
	return Vector2(left - spare, right + overscroll_right + spare)

func _alive_players() -> Array[Player25D]:
	var out: Array[Player25D] = []
	for n in get_tree().get_nodes_in_group("players"):
		var p: Player25D = n as Player25D
		if p and p.alive:
			out.append(p)
	return out

func _clamp_players(players: Array[Player25D], half_w: float) -> void:
	var left: float = maxf(global_position.x - half_w, float(lock_left)) + edge_margin
	var right: float = minf(global_position.x + half_w, float(lock_right)) - edge_margin
	for p in players:
		p.global_position.x = clampf(p.global_position.x, left, maxf(left, right))

func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)
