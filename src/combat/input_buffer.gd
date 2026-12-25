class_name InputBuffer
extends RefCounted
## 輸入緩衝：保留最近 window_ms 毫秒內的指令，收招瞬間自動銜接。

var window_ms: int = 150
var _entries: Array[Dictionary] = []

func push(action: StringName) -> void:
	_entries.append({"action": action, "t": _now_ms()})
	_prune()

func has(action: StringName) -> bool:
	_prune()
	for e in _entries:
		if e["action"] == action:
			return true
	return false

func consume(action: StringName) -> bool:
	_prune()
	for i in _entries.size():
		if _entries[i]["action"] == action:
			_entries.remove_at(i)
			return true
	return false

func clear() -> void:
	_entries.clear()

func _prune() -> void:
	var now: int = _now_ms()
	_entries = _entries.filter(func(e: Dictionary) -> bool: return now - int(e["t"]) <= window_ms)

## 用物理影格換算，手機掉幀時緩衝不會提早過期。
func _now_ms() -> int:
	return Engine.get_physics_frames() * 1000 / Engine.physics_ticks_per_second
