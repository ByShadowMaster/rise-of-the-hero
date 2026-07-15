class_name EnemyData
extends Resource
## Data definition for spawnable enemies.

@export var id: StringName = &""
@export var display_name: String = ""
@export var max_health: int = 10
@export var attack_damage: int = 2
@export var defense: int = 0
@export var move_speed: float = 3.0
@export var detection_range: float = 8.0
@export var attack_range: float = 2.0
@export var attack_cooldown: float = 1.0
@export var experience_reward: int = 5
@export var gold_reward_min: int = 0
@export var gold_reward_max: int = 5
@export var loot_table: LootTableData
@export var scene: PackedScene
