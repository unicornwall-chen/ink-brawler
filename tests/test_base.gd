class_name TestBase
extends Node
## 測試共用：檢查、等待、切場景、模擬輸入。

var fails: int = 0
var checks: int = 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() == "headless":
		get_window().size = Vector2i(1920, 1080)   # 讓模擬的觸控座標對得上
	await get_tree().process_frame
	await run()
	print("RESULT %d/%d passed" % [checks - fails, checks])
	get_tree().quit(1 if fails > 0 else 0)

func run() -> void:
	pass

func check(cond: bool, title: String) -> void:
	checks += 1
	if not cond:
		fails += 1
	print("PASS " if cond else "FAIL ", title)

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout

func go(path: String, sec: float = 0.4) -> void:
	get_tree().change_scene_to_file(path)
	await wait(sec)

func scene() -> Node:
	return get_tree().current_scene

func scene_name() -> String:
	return scene().scene_file_path.get_file() if scene() else ""

func click(pos: Vector2 = Vector2(900, 500)) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = pos
		e.global_position = pos
		Input.parse_input_event(e)
		await wait(0.12)

func tap(pos: Vector2 = Vector2(900, 500)) -> void:
	for down in [true, false]:
		var e := InputEventScreenTouch.new()
		e.index = 0
		e.pressed = down
		e.position = pos
		Input.parse_input_event(e)
		await wait(0.12)

func press_button(text: String) -> bool:
	for b in scene().find_children("*", "Button", true, false):
		if b.text.begins_with(text):
			b.pressed.emit()
			await wait(0.4)
			return true
	return false

func enemies() -> Array:
	return get_tree().get_nodes_in_group("enemies")

func nearest_enemy(p: Node2D) -> Enemy25D:
	var best: Enemy25D = null
	for n in enemies():
		var e: Enemy25D = n as Enemy25D
		if e and e.alive and (best == null or e.global_position.distance_to(p.global_position) < best.global_position.distance_to(p.global_position)):
			best = e
	return best
