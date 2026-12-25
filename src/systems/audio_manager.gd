extends Node
## AudioManager（Autoload）：配樂淡入淡出、環境聲、音效池與音量設定。
## 換音樂：用同名 .ogg 蓋掉 assets/audio/bgm/ 裡的檔案即可，不用改程式。
## 音效可放多個變化：檔名加 _1、_2、_3，播放時會隨機挑一個。
## 語音在 assets/audio/voice/：角色id_atk（出招）、_skill、_ult、_hurt、_down、_say_N（頭目喊第 N 招）。

const BGM_DIR: String = "res://assets/audio/bgm/%s.ogg"
const AMB_DIR: String = "res://assets/audio/amb/%s.ogg"
const SFX_DIR: String = "res://assets/audio/sfx/%s.wav"
const VOICE_DIR: String = "res://assets/audio/voice/%s.ogg"
const POOL_SIZE: int = 20
const MIN_GAP: float = 0.045        # 同一音效最短間隔，避免多段命中疊成爆音

## 關卡（0 起算）對應的配樂與環境聲
const STAGE_BGM: Array[String] = ["bgm_ch1", "bgm_ch1", "bgm_ch1", "bgm_ch2", "bgm_ch2", "bgm_ch2", "bgm_ch3", "bgm_ch3", "bgm_ch4", "bgm_ch4"]
const STAGE_AMB: Array[String] = ["amb_rain", "amb_water", "amb_rain", "amb_wind", "amb_wind", "amb_wind", "amb_wind", "amb_temple", "amb_abyss", "amb_abyss"]

var current_bgm: String = ""
var current_amb: String = ""
var _music: Array[AudioStreamPlayer] = []
var _active: int = 0
var _fades: Array[Tween] = [null, null]
var _amb: AudioStreamPlayer
var _amb_tw: Tween
var _pool: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}       # id -> Array[AudioStream]
var _last_play: Dictionary = {}     # id -> 上次播放時間
var _clock: float = 0.0
var _rng := RandomNumberGenerator.new()
var _js: JavaScriptObject           # 網頁版的所有聲音交給 web/ink_audio.js 播放
var _voice_until: Dictionary = {}   # 每個角色下次可以出聲的時間

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_make_bus("Music", "Master")
	_make_bus("SFX", "Master")
	_make_bus("Voice", "Master")
	_make_bus("Ambience", "SFX")
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Ambience"), -2.0)
	var lim := AudioEffectHardLimiter.new()
	lim.ceiling_db = -1.0
	AudioServer.add_bus_effect(0, lim)
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		add_child(p)
		_music.append(p)
	_amb = AudioStreamPlayer.new()
	_amb.bus = "Ambience"
	add_child(_amb)
	for i in POOL_SIZE:
		var s := AudioStreamPlayer.new()
		s.bus = "SFX"
		add_child(s)
		_pool.append(s)
	if OS.has_feature("web"):
		_js = JavaScriptBridge.get_interface("InkAudio")
	apply_volumes(SaveGame.music_volume, SaveGame.sfx_volume, SaveGame.voice_volume)

func _exit_tree() -> void:
	for p in _music + _pool + [_amb]:
		p.stop()
		p.stream = null
	_streams.clear()

func _process(delta: float) -> void:
	_clock += delta

func _make_bus(bus_name: String, send: String) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	AudioServer.add_bus()
	var i: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, bus_name)
	AudioServer.set_bus_send(i, send)

## 0～1 的滑桿值。0 為靜音。
func apply_volumes(music: float, sfx_v: float, voice_v: float) -> void:
	for pair in [["Music", music], ["SFX", sfx_v], ["Voice", voice_v]]:
		var i: int = AudioServer.get_bus_index(pair[0])
		var v: float = float(pair[1])
		AudioServer.set_bus_mute(i, v <= 0.001)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v * v, 0.0001)))
	if _js:
		_js.setVolumes(music * music, sfx_v * sfx_v, voice_v * voice_v)

# ---------------- 配樂 ----------------
func play_bgm(id: String, fade: float = 1.0) -> void:
	if _js:
		if id != current_bgm or id.begins_with("jingle"):
			_js.playMusic(id, fade)
		current_bgm = id
		return
	if id == current_bgm and _music[_active].playing:
		return
	var path: String = BGM_DIR % id
	if not ResourceLoader.exists(path):
		push_warning("找不到配樂：" + path)
		return
	_fade_out(_active, fade)
	_active = 1 - _active
	current_bgm = id
	var st: AudioStream = load(path)
	if st is AudioStreamOggVorbis:
		(st as AudioStreamOggVorbis).loop = not id.begins_with("jingle")
	var p: AudioStreamPlayer = _music[_active]
	if _fades[_active] and _fades[_active].is_valid():
		_fades[_active].kill()
	p.stop()
	p.stream = st
	p.volume_db = -40.0 if fade > 0.05 else 0.0
	p.play()
	if fade > 0.05:
		_fades[_active] = create_tween()
		_fades[_active].tween_property(p, "volume_db", 0.0, fade).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func stop_bgm(fade: float = 0.8) -> void:
	if _js:
		_js.playMusic("", fade)
		current_bgm = ""
		return
	_fade_out(_active, fade)
	current_bgm = ""

func play_stage_bgm(stage_index: int, fade: float = 1.0) -> void:
	play_bgm(STAGE_BGM[clampi(stage_index, 0, STAGE_BGM.size() - 1)], fade)

func play_boss_bgm(stage_index: int) -> void:
	play_bgm("bgm_final" if stage_index >= STAGE_BGM.size() - 1 else "bgm_boss", 0.25)

func _fade_out(i: int, fade: float) -> void:
	var p: AudioStreamPlayer = _music[i]
	if not p.playing:
		return
	if _fades[i] and _fades[i].is_valid():
		_fades[i].kill()
	_fades[i] = create_tween()
	_fades[i].tween_property(p, "volume_db", -50.0, maxf(fade, 0.03)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_fades[i].tween_callback(p.stop)

# ---------------- 環境聲 ----------------
func play_ambience(id: String) -> void:
	if id == current_amb:
		return
	current_amb = id
	if _js:
		_js.playAmbience(id)
		return
	if _amb_tw and _amb_tw.is_valid():
		_amb_tw.kill()
	_amb_tw = create_tween()
	if _amb.playing:
		_amb_tw.tween_property(_amb, "volume_db", -45.0, 0.6)
	_amb_tw.tween_callback(func() -> void:
		_amb.stop()
		var path: String = AMB_DIR % id
		if id == "" or not ResourceLoader.exists(path):
			return
		var st: AudioStream = load(path)
		if st is AudioStreamOggVorbis:
			(st as AudioStreamOggVorbis).loop = true
		_amb.stream = st
		_amb.volume_db = -45.0
		_amb.play())
	if id != "":
		_amb_tw.tween_property(_amb, "volume_db", 0.0, 1.2)

func play_stage_ambience(stage_index: int) -> void:
	play_ambience(STAGE_AMB[clampi(stage_index, 0, STAGE_AMB.size() - 1)])

# ---------------- 音效 ----------------
func _variants(id: String) -> Array:
	if _streams.has(id):
		return _streams[id]
	var out: Array = []
	var dir: String = SFX_DIR if not _is_voice(id) else VOICE_DIR
	if ResourceLoader.exists(dir % id):
		out.append(load(dir % id))
	for i in range(1, 6):
		var path: String = dir % ("%s_%d" % [id, i])
		if not ResourceLoader.exists(path):
			break
		out.append(load(path))
	if out.is_empty():
		push_warning("找不到音效：" + id)
	_streams[id] = out
	return out

const VOICE_WHO: Array[String] = ["qinglan", "tiebi", "yanzi", "hongxiu", "xuanji", "moying", "mozu", "mogong", "moquan", "moqi", "modun", "mofa", "moyuan", "moseng"]

func _is_voice(id: String) -> bool:
	return id.get_slice("_", 0) in VOICE_WHO or id.begins_with("boss_mo")

## 角色出聲。同一人不會自己疊自己：gap 是最短間隔；force 用在喊招式名、陣亡，一定會出聲。
func voice(who: Object, id: String, gap: float = 0.5, force: bool = false, volume_db: float = 0.0, pitch: float = 1.0) -> bool:
	var k: int = who.get_instance_id() if who else 0
	if not force and _clock < float(_voice_until.get(k, -1.0)):
		return false
	_voice_until[k] = _clock + gap
	if _js:
		return float(_js.playSound(id, db_to_linear(volume_db), pitch, 0.0)) > 0.0
	var v: Array = _variants(id)
	if v.is_empty():
		return false
	_play_native(v, "Voice", volume_db, pitch)
	return true

## 進關前先載入，避免第一次出招時卡頓。
func warm(ids: Array) -> void:
	if _js:
		return
	for id in ids:
		_variants(String(id))

func sfx(id: String, volume_db: float = 0.0, pitch: float = 1.0, pitch_rand: float = 0.05) -> void:
	if _clock - float(_last_play.get(id, -10.0)) < MIN_GAP:
		return
	_last_play[id] = _clock
	var pr: float = maxf(0.1, pitch * _rng.randf_range(1.0 - pitch_rand, 1.0 + pitch_rand))
	if _js:
		_js.playSound(id, db_to_linear(volume_db), pr, 0.0)
		return
	var v: Array = _variants(id)
	if not v.is_empty():
		_play_native(v, "SFX", volume_db, pr)

func _play_native(v: Array, bus_name: String, volume_db: float, pitch: float) -> void:
	var p: AudioStreamPlayer = _free_player()
	p.bus = bus_name
	p.stream = v[_rng.randi() % v.size()]
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()

func _free_player() -> AudioStreamPlayer:
	var oldest: AudioStreamPlayer = _pool[0]
	var pos: float = -1.0
	for p in _pool:
		if not p.playing:
			return p
		if p.get_playback_position() > pos:
			pos = p.get_playback_position()
			oldest = p
	return oldest
