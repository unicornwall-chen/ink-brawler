extends Node
## SaveGame（Autoload）：闖關進度與音量設定，存在 user://save.cfg。

const PATH: String = "user://save.cfg"

var music_volume: float = 0.9
var sfx_volume: float = 0.8
var has_progress: bool = false
var stage_index: int = 0
var hero_id: String = "qinglan"
var difficulty_path: String = "res://src/resources/difficulties/normal.tres"
var score: int = 0
var best_score: int = 0

func _enter_tree() -> void:
	load_file()

func load_file() -> void:
	var c := ConfigFile.new()
	if c.load(PATH) != OK:
		return
	music_volume = clampf(float(c.get_value("audio", "music", music_volume)), 0.0, 1.0)
	sfx_volume = clampf(float(c.get_value("audio", "sfx", sfx_volume)), 0.0, 1.0)
	best_score = int(c.get_value("record", "best_score", 0))
	stage_index = int(c.get_value("run", "stage", 0))
	hero_id = String(c.get_value("run", "hero", hero_id))
	score = int(c.get_value("run", "score", 0))
	var d: String = String(c.get_value("run", "difficulty", difficulty_path))
	if ResourceLoader.exists(d):
		difficulty_path = d
	has_progress = stage_index > 0 and stage_index < 10

func save_file() -> void:
	var c := ConfigFile.new()
	c.set_value("audio", "music", music_volume)
	c.set_value("audio", "sfx", sfx_volume)
	c.set_value("record", "best_score", best_score)
	if has_progress:
		c.set_value("run", "stage", stage_index)
		c.set_value("run", "hero", hero_id)
		c.set_value("run", "difficulty", difficulty_path)
		c.set_value("run", "score", score)
	c.save(PATH)

## 進入第 2 關以後才記錄，避免誤按「開始闖關」就蓋掉舊進度。
func store_progress() -> void:
	if GameData.stage_index <= 0 or GameData.stage_index >= GameData.stages.size():
		return
	has_progress = true
	stage_index = GameData.stage_index
	hero_id = String(GameData.current_character()["id"])
	difficulty_path = GameData.difficulty_path
	score = GameData.score
	save_file()

func restore_progress() -> void:
	GameData.stage_index = stage_index
	GameData.score = score
	GameData.difficulty_path = difficulty_path
	for i in GameData.characters.size():
		if String(GameData.characters[i]["id"]) == hero_id:
			GameData.selected = i

func finish_run() -> void:
	best_score = maxi(best_score, GameData.score)
	has_progress = false
	stage_index = 0
	save_file()

func set_volumes(music: float, sfx_v: float) -> void:
	music_volume = music
	sfx_volume = sfx_v
	AudioManager.apply_volumes(music, sfx_v)
