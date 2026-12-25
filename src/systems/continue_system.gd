extends Node
## ContinueSystem（Autoload）：街機 10 秒接關。
## 多人時單人倒地不暫停隊友；全滅才共同倒數。

signal countdown_started(player: Actor25D, seconds: float)
signal countdown_tick(seconds_left: int)
signal continued(player: Actor25D)
signal game_over()

const COUNTDOWN: float = 10.0
const REVIVE_INVULN: float = 3.0
const SHOCKWAVE_RADIUS: float = 220.0

var continues_left: int = 5
var _pending: Dictionary = {}   # player -> time left
var continues_used: int = 0
var _is_over: bool = false

func reset(limit: int) -> void:
	continues_left = limit
	continues_used = 0
	_pending.clear()
	_is_over = false

func on_player_down(player: Actor25D) -> void:
	if continues_left <= 0:
		_check_all_down()
		return
	_pending[player] = COUNTDOWN
	countdown_started.emit(player, COUNTDOWN)

func _process(delta: float) -> void:
	if _pending.is_empty():
		return
	for p in _pending.keys():
		if not is_instance_valid(p):
			_pending.erase(p)
			continue
		var before: int = int(ceil(float(_pending[p])))
		_pending[p] = float(_pending[p]) - delta
		var after: int = int(ceil(float(_pending[p])))
		if after != before:
			countdown_tick.emit(maxi(after, 0))
			AudioManager.sfx("tick", 0.0, 1.0 if after > 3 else 1.25, 0.0)
		if float(_pending[p]) <= 0.0:
			_pending.erase(p)
			_check_all_down()   # 倒數走完等於放棄接關

func time_left(player: Actor25D) -> float:
	return float(_pending.get(player, 0.0))

## 玩家按下接關。
func request_continue(player: Actor25D) -> bool:
	if not _pending.has(player) or continues_left <= 0:
		return false
	_pending.erase(player)
	continues_left -= 1
	continues_used += 1
	_revive(player)
	return true

func _revive(player: Actor25D) -> void:
	player.alive = true
	player.hp = player.max_hp
	player.poise = player.max_poise
	player.z_height = 600.0
	player.z_velocity = 0.0
	player.set_invuln(&"revive", true)
	AudioManager.sfx("continue")
	if player.hurtbox:
		player.hurtbox.set_deferred("monitoring", false)
	if player.state_machine:
		player.state_machine.transition_to("Idle")
	var cb: Callable = func(_impact: float) -> void:
		_shockwave(player)
	player.landed.connect(cb, CONNECT_ONE_SHOT)
	_blink(player)
	continued.emit(player)

func _shockwave(player: Actor25D) -> void:
	for n in player.get_tree().get_nodes_in_group("enemies"):
		var e: Actor25D = n as Actor25D
		if e and e.alive and e.global_position.distance_to(player.global_position) <= SHOCKWAVE_RADIUS:
			e.apply_knockback(Vector3(420.0, 0.0, 520.0), 1 if e.global_position.x >= player.global_position.x else -1)
			if e.state_machine:
				e.state_machine.transition_to("Knockdown")

func _blink(player: Actor25D) -> void:
	var tw: Tween = player.create_tween()
	var steps: int = int(REVIVE_INVULN / 0.15)
	for i in steps:
		tw.tween_property(player, "modulate:a", 0.3 if i % 2 == 0 else 1.0, 0.15)
	tw.tween_callback(func() -> void:
		if is_instance_valid(player):
			player.modulate.a = 1.0
			player.set_invuln(&"revive", false)
			if player.hurtbox:
				player.hurtbox.set_deferred("monitoring", true))

func all_players_down() -> bool:
	var players: Array[Node] = get_tree().get_nodes_in_group("players")
	if players.is_empty():
		return false
	for n in players:
		var p: Actor25D = n as Actor25D
		if p and p.alive:
			return false
	return true

func _check_all_down() -> void:
	if not _is_over and _pending.is_empty() and all_players_down():
		_is_over = true
		game_over.emit()
