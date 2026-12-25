class_name DifficultyConfig
extends Resource
## 難度設定：影響圍攻令牌、格擋／閃避、掉落、接關與分數，而不只是血量。

enum Level { 初入江湖, 俠客行, 宗師境, 修羅道 }

@export var display_name: String = "俠客行"
@export var level: Level = Level.俠客行
@export var attack_tokens: int = 2
@export var block_chance: float = 0.1
@export var dodge_chance: float = 0.08
@export var food_drop_rate: float = 0.35
@export var continue_limit: int = 5
@export var score_multiplier: float = 1.0
@export var enemy_damage_multiplier: float = 1.0
@export var enemy_hp_multiplier: float = 1.0
@export var enemy_count_multiplier: float = 1.0
@export var token_hold_time: float = 1.6
