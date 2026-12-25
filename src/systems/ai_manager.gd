extends Node
## AIManager（Autoload）：Attack Token 圍攻控制器。
## 同時能出手的敵人上限 = 難度令牌數；沒搶到令牌的敵人維持包抄走位與挑釁。

signal token_granted(enemy: Node)
signal token_released(enemy: Node)

var difficulty: DifficultyConfig
var player_count: int = 1
var _holders: Dictionary = {}   # enemy instance id -> expire time (sec)
var _waiting: Array[Node] = []
var _clock: float = 0.0          # 可暫停的時鐘

func _ready() -> void:
	if difficulty == null:
		difficulty = DifficultyConfig.new()

func set_difficulty(d: DifficultyConfig) -> void:
	difficulty = d
	_holders.clear()
	_waiting.clear()

func token_limit() -> int:
	var base: int = difficulty.attack_tokens if difficulty else 2
	# 多人時依人數略增，避免多人時敵人完全不出手
	return base + maxi(0, player_count - 1)

func request_token(enemy: Node) -> bool:
	_expire()
	var id: int = enemy.get_instance_id()
	if _holders.has(id):
		return true
	if _holders.size() < token_limit():
		var hold: float = difficulty.token_hold_time if difficulty else 1.6
		_holders[id] = _clock + hold
		_waiting.erase(enemy)
		token_granted.emit(enemy)
		return true
	if enemy not in _waiting:
		_waiting.append(enemy)
	return false

## 已經出手的敵人保留令牌到招式結束，否則長招放到一半會多出一個人來圍毆。
func extend_token(enemy: Node, sec: float) -> void:
	_holders[enemy.get_instance_id()] = _clock + sec

func release_token(enemy: Node) -> void:
	if _holders.erase(enemy.get_instance_id()):
		token_released.emit(enemy)

func holders_count() -> int:
	_expire()
	return _holders.size()

func _expire() -> void:
	var now: float = _clock
	for id in _holders.keys():
		if now >= float(_holders[id]) or instance_from_id(id) == null:
			_holders.erase(id)

func _physics_process(delta: float) -> void:
	_clock += delta
	_expire()

## 多人難度縮放
func scaled_enemy_count(base: int) -> int:
	var d: float = difficulty.enemy_count_multiplier if difficulty else 1.0
	return maxi(1, int(round(base * d * (1.0 + 0.5 * float(player_count - 1)))))

func scaled_boss_hp(base: float) -> float:
	var d: float = difficulty.enemy_hp_multiplier if difficulty else 1.0
	return base * d * (1.0 + 0.6 * float(player_count - 1))
