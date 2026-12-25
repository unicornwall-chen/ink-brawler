extends Node
## GameData（Autoload）：角色、關卡、劇情資料，以及目前選擇與進度。

var characters: Array[Dictionary] = [
	{"id": "qinglan", "name": "青嵐", "title": "均衡劍客", "desc": "四段長劍：刺、撩、掃、挑，攻守平均。絕技突進後放出貫穿劍氣，適合清一整排敵人。", "hp": 100.0, "walk": 330.0, "run": 600.0, "dmg": 1.0, "skill": "流雲劍氣", "ult": "萬里霜天"},
	{"id": "tiebi", "name": "鐵筆", "title": "重擊", "desc": "三段重擊，出招不會被打斷，能打破盾牌。絕技跳起重砸地面，震飛四周敵人。", "hp": 130.0, "walk": 280.0, "run": 510.0, "dmg": 1.3, "skill": "鎮山一擊", "ult": "筆落山河"},
	{"id": "yanzi", "name": "燕子", "title": "敏捷", "desc": "五段快攻，最後一段穿身而過。絕技一路穿過敵人再回身斬，專打落單的弓手與法師。", "hp": 85.0, "walk": 400.0, "run": 720.0, "dmg": 0.8, "skill": "燕返", "ult": "千羽歸巢"},
	{"id": "hongxiu", "name": "紅袖", "title": "範圍", "desc": "三段長鞭，第二鞭回掃身後、第三鞭掃滿一圈。絕技把遠處敵人拉到身前，投擲威力最強。", "hp": 105.0, "walk": 330.0, "run": 600.0, "dmg": 1.0, "skill": "纏絲", "ult": "紅袖漫天"},
	{"id": "xuanji", "name": "玄機", "title": "遠距", "desc": "遠距離擲符，會微微追蹤，第三擊往上中下三路散開。絕技引落雷點名，血量較低要保持距離。", "hp": 80.0, "walk": 320.0, "run": 580.0, "dmg": 1.1, "skill": "五雷符", "ult": "天罡符陣"},
	{"id": "moying", "name": "墨影", "title": "反擊", "desc": "站定不動時會撐傘擋住正面攻擊並彈回箭矢。絕技架傘等待，被打的瞬間反擊四周。", "hp": 110.0, "walk": 320.0, "run": 580.0, "dmg": 0.9, "skill": "傘舞", "ult": "墨雨傾城"},
]

var stages: Array[Dictionary] = [
	{"name": "第一關　雨巷", "waves": 4, "boss": "墨卒頭目", "intro": [["{hero}", "這場雨……怎麼是黑的？"], ["{guide}", "墨傀就在前面，小心。"]], "outro": [["{scout}", "你們也是來查墨雨的？"], ["{hero}", "看來，我們的目標一樣。"]]},
	{"name": "第二關　石橋渡口", "waves": 6, "boss": "墨犬王", "intro": [["鐵筆", "渡口的船全被墨染了，過不了河。"], ["紅袖", "那就打過去。"]], "outro": [["玄機", "墨傀身上有一塊硯台碎片，上面刻著「五色」。"], ["墨影", "傳說中能封印墨煞的五色硯……碎了？"]]},
	{"name": "第三關　煙雨樓", "waves": 6, "boss": "墨樓主", "intro": [["青嵐", "煙雨樓裡有墨傀的頭目，碎片應該在他身上。"]], "outro": [["墨樓主", "你們……擋不住墨煞……"], ["{hero}", "第一塊碎片，拿到了。"], ["旁白", "六人決定同行，往塞北尋找其餘碎片。"]]},
	{"name": "第四關　邊關烽台", "waves": 6, "boss": "墨騎將", "intro": [["鐵筆", "邊關的守軍全被墨染成了墨騎。"]], "outro": [["燕子", "烽台上有字：「硯在流沙古城」。"]]},
	{"name": "第五關　黃沙驛站", "waves": 6, "boss": "墨盾統領", "intro": [["紅袖", "風沙裡混著墨，眼睛都快睜不開了。"]], "outro": [["玄機", "前面就是流沙古城。"]]},
	{"name": "第六關　流沙古城", "waves": 8, "boss": "墨沙將軍", "intro": [["墨影", "小心，這裡的墨比別處濃。"]], "outro": [["旁白", "第一方五色硯重現，硯中映出一幅未完成的畫。"], ["青嵐", "原來墨煞……是丹青子沒畫完的那幅畫。"]]},
	{"name": "第七關　雲棧蜀道", "waves": 6, "boss": "墨猿王", "intro": [["燕子", "棧道又窄又滑，別掉下去。"]], "outro": [["{hero}", "{ally}！你身上的墨……"]]},
	{"name": "第八關　古寺鐘樓", "waves": 8, "boss": "墨染方丈", "intro": [["玄機", "古寺裡或許有驅墨的方法。"]], "outro": [["{ally}", "謝謝你們……我差點就忘了自己是誰。"], ["鐵筆", "走吧，墨淵就在前面。"]]},
	{"name": "第九關　墨淵入口", "waves": 8, "boss": "墨煞先鋒", "intro": [["墨影", "這裡連聲音都被墨吞掉了。"]], "outro": [["{hero}", "五色硯都齊了，最後一戰。"]]},
	{"name": "第十關　墨淵深處", "waves": 8, "boss": "墨煞", "intro": [["墨煞", "你們的顏色……也會成為我的墨。"], ["{hero}", "人間的顏色，不會交給你。"]], "outro": [["旁白", "五色硯同時亮起，六位俠客以劍氣為筆，補完了那幅畫。"], ["旁白", "墨煞被重新封入畫中，黑墨散去，天地一點一點回到原本的顏色。"], ["{hero}", "江湖很大，我們還會再見面的。"], ["旁白", "—— 全劇終 ——"]]},
]

## 墨煞第二階段開場台詞（頭目血量降到一半時顯示）。
var boss_phase2_line: Array = ["墨煞", "畫不完的……就由我來畫完！"]

var prologue: Array = [
	["旁白", "百年前，畫師丹青子以一支神筆，將墨煞封入一幅未完成的畫中。"],
	["旁白", "如今封印鬆動，黑墨化作墨雨，落下之處，人間的顏色一點點消失。"],
	["旁白", "被墨沾染的人與獸，成了只會攻擊的墨傀。"],
	["旁白", "六位俠客，各自踏上了尋找五色硯的路。"],
]

var selected: int = 0
var stage_index: int = 0
var difficulty_path: String = "res://src/resources/difficulties/normal.tres"
var score: int = 0
var play_sec: float = 0.0           # 這一輪玩了多久（只算關卡內）
var resume: Dictionary = {}         # 讀取關卡途中的存檔時，stage.gd 進場會用它還原，用完就清空

func current_character() -> Dictionary:
	return characters[selected]

func reset_run() -> void:
	stage_index = 0
	score = 0
	play_sec = 0.0
	resume = {}

func hero_name() -> String:
	return String(current_character()["name"])

## 把 {hero} 等代號換成角色名。玩家選到台詞原本的說話者時換人說，避免自己接自己的話。
func resolve_lines(src: Array) -> Array:
	var hero: String = hero_name()
	var names: Dictionary = {
		"{hero}": hero,
		"{ally}": "燕子" if hero == "紅袖" else "紅袖",
		"{guide}": "鐵筆" if hero == "青嵐" else "青嵐",
		"{scout}": "墨影" if hero == "燕子" else "燕子",
	}
	var out: Array = []
	for l in src:
		var sp: String = String(l[0])
		var tx: String = String(l[1])
		for k in names:
			sp = sp.replace(k, names[k])
			tx = tx.replace(k, names[k])
		out.append([sp, tx])
	return out

const BOSS_ART: Dictionary = {"墨樓主": "boss_molouzhu", "墨煞": "boss_mosha_p1"}

## 說話者的立繪路徑；旁白沒有立繪，回傳空字串。
func portrait_path(speaker: String) -> String:
	for c in characters:
		if String(c["name"]) == speaker:
			return "res://assets/chars/%s_full.png" % c["id"]
	if BOSS_ART.has(speaker):
		return "res://assets/chars/%s_full.png" % BOSS_ART[speaker]
	return ""

## 重新挑戰本關時，分數要回到進關前。
var stage_start_score: int = 0
