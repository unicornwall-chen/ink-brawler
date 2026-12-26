class_name ItemData
extends Resource
## 道具資料。三類：補血、限次兵器、法寶，都收進行囊由玩家選用。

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

func id() -> String:
	return resource_path.get_file().get_basename()

## 撿到先放進行囊，要用時再選。行囊滿了：補血直接吃、兵器直接裝上，法寶才撿不起來。
func apply_pickup(player: Player25D) -> bool:
	if player.treasures.size() < Player25D.BAG_SIZE:
		player.treasures.append(self)
		return true
	if kind == Kind.TREASURE or (kind == Kind.HEAL and player.hp >= player.max_hp):
		return false
	apply_active(player)
	return true

func apply_active(player: Player25D) -> void:
	match kind:
		Kind.HEAL:
			player.heal(heal_amount)
			AudioManager.sfx("heal")
			Fx.label(Fx.parent_of(player), player.global_position, 280.0, "氣血 +%d" % int(heal_amount), Color(0.70, 1.0, 0.70), 46)
			return
		Kind.WEAPON:
			player.equip_weapon(id(), weapon_uses, weapon_damage_bonus)
			AudioManager.sfx("brush")
			Fx.label(Fx.parent_of(player), player.global_position, 280.0, "%s　%d 擊" % [item_name, weapon_uses], Color(1.0, 0.86, 0.5), 46)
			return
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

## 行囊列下方的一行說明。
func short_text() -> String:
	match kind:
		Kind.HEAL:
			return "%s：回血 %d" % [item_name, int(heal_amount)]
		Kind.WEAPON:
			return "%s：普攻 %d 擊加重" % [item_name, weapon_uses]
	match treasure:
		Treasure.INVINCIBLE:
			return "金剛符：無敵 %d 秒" % int(duration)
		Treasure.HASTE:
			return "疾風符：加速 %d 秒" % int(duration)
		Treasure.FREEZE_ALL:
			return "冰魄珠：定住全場 %d 秒" % int(duration)
	return item_name
