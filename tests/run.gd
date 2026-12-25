extends Node
## 測試入口：godot --headless --path . res://tests/run.tscn -- combat（或 flow、mobile、bot 0 qinglan）
func _ready() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var t: Node = load("res://tests/test_%s.gd" % (a[0] if a.size() > 0 else "combat")).new()
	get_tree().root.add_child.call_deferred(t)
