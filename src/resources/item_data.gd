class_name ItemData
extends Resource
## 道具資料。三類：即時回血、限次武器模組、存入 HUD 主動槽的法寶。

enum Kind { HEAL, WEAPON, TREASURE }
enum Treasure { NONE, INVINCIBLE, HASTE, FREEZE_ALL }

@export var item_name: String = ""
@export var kind: Kind = Kind.HEAL
@export var icon: Texture2D
@export var heal_amount: float = 30.0
@export var weapon_uses: int = 5
@export var weapon_damage_bonus: float = 1.5
@export var weapon_skill_override: SkillData
@export var treasure: Treasure = Treasure.NONE
@export var duration: float = 5.0
@export var score_value: int = 100

func apply_pickup(player: Player25D) -> bool:
	match kind:
		Kind.HEAL:
			player.heal(heal_amount)
			return true
		Kind.WEAPON:
			player.set_meta("weapon_uses", weapon_uses)
			player.set_meta("weapon_bonus", weapon_damage_bonus)
			return true
		Kind.TREASURE:
			if player.treasures.size() >= 2:
				return false
			player.treasures.append(self)
			return true
	return false

func apply_active(player: Player25D) -> void:
	var tree: SceneTree = player.get_tree()
	match treasure:
		Treasure.INVINCIBLE:
			player.set_invuln(&"item", true, duration)
			AudioManager.sfx("item_invincible")
		Treasure.HASTE:
			player.start_haste(1.6, duration)
			AudioManager.sfx("item_haste")
		Treasure.FREEZE_ALL:
			AudioManager.sfx("item_freeze")
			for n in tree.get_nodes_in_group("enemies"):
				var e: Actor25D = n as Actor25D
				if e:
					e.freeze(duration)
