extends Node
## SaveGame（Autoload）：存檔。全部存在一個 JSON 檔 user://ink_heroes_save.json，可匯出、匯入。
##
## 檔案格式（版本 1）：
## {
##   "format": "ink-heroes-save", "version": 1,
##   "settings": {"music": 0.9, "sfx": 0.8, "voice": 0.9},
##   "record": {"best_score": 0},
##   "slots": {
##     "auto": {存檔}, "1": {存檔}, "2": {存檔}, "3": {存檔}      ← 沒存過的欄位不會出現
##   }
## }
## 存檔：{"hero": "qinglan", "stage": 1～10, "zone": 1～8, "hp": 0～1, "ult": 0～100, "treasures": ["treasure_haste"],
##        "difficulty": "normal", "score": 0, "play_sec": 0, "saved_at": "2026-12-25 12:36"}

const FORMAT: String = "ink-heroes-save"
const VERSION: int = 1
const PATH: String = "user://ink_heroes_save.json"
const OLD_PATH: String = "user://save.cfg"          # v0.3 以前的存檔，第一次開啟時自動轉換
const AUTO: String = "auto"
const SLOTS: Array[String] = ["auto", "1", "2", "3"]
const DIFFS: Array[String] = ["easy", "normal", "master", "shura"]
const DIFF_PATH: String = "res://src/resources/difficulties/%s.tres"

signal changed()

var music_volume: float = 0.9
var sfx_volume: float = 0.85
var voice_volume: float = 0.9
var best_score: int = 0
var slots: Dictionary = {}

# 目前這一輪的自動存檔（標題畫面「繼續」用）
var has_progress: bool:
	get: return slots.has(AUTO)
	set(v):
		if not v:
			slots.erase(AUTO)

func _enter_tree() -> void:
	load_file()

# ---------------- 讀寫檔案 ----------------
func load_file() -> void:
	if FileAccess.file_exists(PATH):
		var err: String = apply_text(FileAccess.get_file_as_string(PATH), true)
		if err != "":
			push_warning("存檔讀不出來：" + err)
	elif FileAccess.file_exists(OLD_PATH):
		_convert_old()
		save_file()

func save_file() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f == null:
		push_warning("無法寫入存檔")
		return
	f.store_string(to_text())
	f.close()
	changed.emit()

func to_text() -> String:
	return JSON.stringify({
		"format": FORMAT, "version": VERSION,
		"settings": {"music": music_volume, "sfx": sfx_volume, "voice": voice_volume},
		"record": {"best_score": best_score},
		"slots": slots,
	}, "  ", false)

## 套用一份存檔內容。回傳錯誤說明，空字串代表成功。
## replace：true 整份取代（開機讀檔）；false 只蓋掉檔案裡有的欄位（匯入）。
func apply_text(text: String, replace: bool) -> String:
	var j := JSON.new()
	if j.parse(text) != OK or not (j.data is Dictionary):
		return "檔案內容不是存檔"
	var d: Dictionary = j.data
	if String(d.get("format", "")) != FORMAT:
		return "這不是《水墨群俠傳》的存檔"
	if int(d.get("version", 0)) > VERSION:
		return "存檔來自較新的版本，請先更新遊戲"
	var got: Dictionary = {}
	var raw: Variant = d.get("slots", {})
	if raw is Dictionary:
		for k in SLOTS:
			if (raw as Dictionary).get(k) is Dictionary:
				var s: Dictionary = _clean(raw[k])
				if not s.is_empty():
					got[k] = s
	if not replace and got.is_empty():
		return "檔案裡沒有可用的存檔"
	if replace:
		slots = got
		var st: Variant = d.get("settings", {})
		if st is Dictionary:
			music_volume = clampf(float(st.get("music", music_volume)), 0.0, 1.0)
			sfx_volume = clampf(float(st.get("sfx", sfx_volume)), 0.0, 1.0)
			voice_volume = clampf(float(st.get("voice", voice_volume)), 0.0, 1.0)
	else:
		slots.merge(got, true)
	var rec: Variant = d.get("record", {})
	if rec is Dictionary:
		best_score = maxi(best_score if not replace else 0, int(rec.get("best_score", 0)))
	return ""

## 檢查並修正一筆存檔，避免被改壞的檔案讓遊戲當掉。
func _clean(s: Dictionary) -> Dictionary:
	var hero: String = String(s.get("hero", ""))
	if _hero_ids().find(hero) < 0:
		return {}
	var diff: String = String(s.get("difficulty", "normal"))
	var tr: Array = []
	if s.get("treasures") is Array:
		for t in s["treasures"]:
			if (String(t).begins_with("treasure_") or String(t).begins_with("heal_") or String(t).begins_with("weapon_")) and ResourceLoader.exists("res://src/resources/items/%s.tres" % String(t).get_file()) and tr.size() < 4:
				tr.append(String(t))
	return {
		"hero": hero,
		"stage": clampi(int(s.get("stage", 1)), 1, 10),
		"zone": clampi(int(s.get("zone", 1)), 1, 8),
		"hp": clampf(float(s.get("hp", 1.0)), 0.05, 1.0),
		"ult": clampf(float(s.get("ult", 0.0)), 0.0, 100.0),
		"treasures": tr,
		"difficulty": diff if diff in DIFFS else "normal",
		"score": maxi(0, int(s.get("score", 0))),
		"play_sec": maxi(0, int(s.get("play_sec", 0))),
		"saved_at": String(s.get("saved_at", "")).left(16),
	}

func _hero_ids() -> Array:
	return ["qinglan", "tiebi", "yanzi", "hongxiu", "xuanji", "moying"]

func _convert_old() -> void:
	var c := ConfigFile.new()
	if c.load(OLD_PATH) != OK:
		return
	music_volume = clampf(float(c.get_value("audio", "music", music_volume)), 0.0, 1.0)
	sfx_volume = clampf(float(c.get_value("audio", "sfx", sfx_volume)), 0.0, 1.0)
	best_score = int(c.get_value("record", "best_score", 0))
	var st: int = int(c.get_value("run", "stage", 0))
	if st > 0 and st < 10:
		slots[AUTO] = _clean({"hero": c.get_value("run", "hero", "qinglan"), "stage": st + 1, "score": c.get_value("run", "score", 0), "difficulty": String(c.get_value("run", "difficulty", "normal")).get_file().get_basename(), "saved_at": now_text()})

func now_text() -> String:
	return Time.get_datetime_string_from_system(false, true).left(16)

# ---------------- 存、讀一筆進度 ----------------
## 把目前進度寫進某個欄位。snap 是關卡提供的細節（戰區、氣血、法寶）。
func store(slot: String, snap: Dictionary = {}) -> void:
	if GameData.stage_index >= GameData.stages.size():
		return
	slots[slot] = _clean({
		"hero": GameData.current_character()["id"], "stage": GameData.stage_index + 1, "zone": int(snap.get("zone", 0)) + 1,
		"hp": snap.get("hp", 1.0), "ult": snap.get("ult", 0.0), "treasures": snap.get("treasures", []),
		"difficulty": GameData.difficulty_path.get_file().get_basename(), "score": GameData.score,
		"play_sec": int(GameData.play_sec), "saved_at": now_text()})
	save_file()

## 讀取某個欄位並換到對應畫面。讀不到回傳空字串。
func restore(slot: String) -> String:
	if not slots.has(slot):
		return ""
	var s: Dictionary = slots[slot]
	GameData.selected = maxi(0, _hero_ids().find(s["hero"]))
	GameData.stage_index = int(s["stage"]) - 1
	GameData.score = int(s["score"])
	GameData.play_sec = float(s["play_sec"])
	GameData.difficulty_path = DIFF_PATH % s["difficulty"]
	GameData.resume = {}
	if int(s["zone"]) > 1:
		GameData.resume = {"zone": int(s["zone"]) - 1, "hp": s["hp"], "ult": s["ult"], "treasures": s["treasures"]}
		return "res://scenes/stage.tscn"      # 存在關卡中途，直接回到那個戰區
	Engine.set_meta("story_mode", "intro")
	return "res://scenes/story.tscn"

func erase(slot: String) -> void:
	slots.erase(slot)
	save_file()

## 例：第 5 關　黃沙驛站（3/6）
func describe(slot: String) -> String:
	if not slots.has(slot):
		return "空的"
	var s: Dictionary = slots[slot]
	var st: Dictionary = GameData.stages[int(s["stage"]) - 1]
	return "%s（%d/%d）" % [st["name"], int(s["zone"]), int(st["waves"])]

## 舊介面：進新關卡時的自動存檔。第 1 關開頭不存，避免誤按「開始闖關」就蓋掉舊進度。
func store_progress() -> void:
	if GameData.stage_index > 0 and GameData.stage_index < GameData.stages.size():
		store(AUTO)

func finish_run() -> void:
	best_score = maxi(best_score, GameData.score)
	slots.erase(AUTO)
	save_file()

func set_volumes(music: float, sfx_v: float, voice_v: float) -> void:
	music_volume = music
	sfx_volume = sfx_v
	voice_volume = voice_v
	AudioManager.apply_volumes(music, sfx_v, voice_v)

# ---------------- 匯出、匯入 ----------------
const FILE_NAME: String = "ink_heroes_save.json"

## done 會收到一句給玩家看的結果。
func export_file(done: Callable) -> void:
	var text: String = to_text()
	if OS.has_feature("web"):
		JavaScriptBridge.get_interface("InkSave").exportFile(FILE_NAME, text)
		done.call("已匯出 " + FILE_NAME)
	elif DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE):
		DisplayServer.file_dialog_show("匯出存檔", OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS), FILE_NAME, false, DisplayServer.FILE_DIALOG_MODE_SAVE_FILE, PackedStringArray(["*.json"]), func(ok: bool, paths: PackedStringArray, _i: int) -> void:
			if ok and paths.size() > 0:
				var f := FileAccess.open(paths[0], FileAccess.WRITE)
				if f:
					f.store_string(text)
					done.call_deferred("已匯出"))
	else:
		done.call("存檔位置：" + ProjectSettings.globalize_path(PATH))

var _js_cb: JavaScriptObject          # 要留著參照，不然瀏覽器回呼時已經被釋放

func import_file(done: Callable) -> void:
	var use: Callable = func(text: String) -> void:
		var err: String = apply_text(text, false)
		if err == "":
			save_file()
		done.call("匯入完成" if err == "" else err)
	if OS.has_feature("web"):
		_js_cb = JavaScriptBridge.create_callback(func(args: Array) -> void: use.call(String(args[0])))
		JavaScriptBridge.get_interface("InkSave").importFile(_js_cb)
	elif DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE):
		DisplayServer.file_dialog_show("匯入存檔", OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS), "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, PackedStringArray(["*.json"]), func(ok: bool, paths: PackedStringArray, _i: int) -> void:
			if ok and paths.size() > 0:
				use.call_deferred(FileAccess.get_file_as_string(paths[0])))
	else:
		done.call("請把存檔放到：" + ProjectSettings.globalize_path(PATH))
