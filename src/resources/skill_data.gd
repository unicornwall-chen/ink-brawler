class_name SkillData
extends Resource
## 資料驅動招式。判定範圍都是「地面上的一塊面積」：x 為左右、y 為縱深、z 為離地高度。
## knockback 的 x 為水平擊退、y 為縱深推移、z 為擊飛高度。

enum Kind { NORMAL, SKILL, ULTIMATE, GRAB }
enum Shape { BOX, ELLIPSE }

## 地面是斜俯視，圓形範圍在畫面上會壓扁成橢圓。
const GROUND_SQUASH: float = 0.46

@export var skill_name: String = ""
@export var animation_name: String = ""
@export var kind: Kind = Kind.NORMAL
@export var damage_multiplier: float = 1.0
@export var base_damage: float = 10.0
@export var poise_damage: float = 5.0
@export var knockback: Vector3 = Vector3.ZERO
@export var hitstop_ms: int = 60
@export var qi_cost: float = 0.0
@export var causes_knockdown: bool = false
@export var combo_index: int = 0
@export var next_combo: SkillData
@export var is_grab: bool = false
@export var screen_wide: bool = false

@export_group("範圍")
@export var shape: Shape = Shape.BOX
@export var reach: float = 110.0        # BOX：前方距離
@export var back: float = 10.0          # BOX：身後距離
@export var depth: float = 42.0         # BOX：縱深半寬
@export var radius: float = 100.0       # ELLIPSE：左右半徑（縱深自動壓扁）
@export var offset: float = 0.0         # ELLIPSE：中心往前偏移
@export var z_reach: float = 150.0      # 可打到的高度差

@export_group("時間")
@export var hit_start: float = 0.13
@export var hit_end: float = 0.25
@export var total: float = 0.45
@export var cancel_at: float = 0.27
@export var step: float = 0.0           # 出手時往前滑步的初速

@export_group("效果")
@export var hits: int = 1
@export var hit_gap: float = 0.1
@export var pull: float = 0.0           # 大於 0：把目標拉到身前這個距離
@export var stun: float = 0.0
@export var guard_break: bool = false
@export var armored: bool = false       # 出招期間不會被打斷
@export var radial: bool = false        # 從中心往外擊退
@export var shake: float = 0.0
@export var projectile: Dictionary = {}
@export var fx: Dictionary = {}

# 舊資料檔相容欄位
@export var y_depth_tolerance: float = 28.0
@export var z_depth_tolerance: float = 40.0
@export var dash_speed: float = 0.0
@export var vfx_scene: PackedScene
@export var cut_in_portrait: Texture2D

func damage() -> float:
	return base_damage * damage_multiplier

## 用字典快速建立招式，招式表用這個寫起來最好讀。
static func make(d: Dictionary) -> SkillData:
	var s := SkillData.new()
	for k in d:
		s.set(k, d[k])
	if d.has("radius") and not d.has("shape"):
		s.shape = Shape.ELLIPSE
	return s
