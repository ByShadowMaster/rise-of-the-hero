class_name BossData
extends EnemyData
## Boss enemy definition with arena, attacks, and rewards.

@export var boss_health_bar_title: String = ""
@export_multiline var intro_text: String = ""
@export_multiline var defeat_text: String = ""
@export var arena_scene: PackedScene
@export var unique_reward: ItemData
@export var progression_item: ItemData
@export var attack_ids: PackedStringArray = PackedStringArray()
@export var attacks: Array[BossAttackData] = []
@export var phase_health_thresholds: PackedFloat32Array = PackedFloat32Array([0.66, 0.33])
@export var melee_range: float = 2.8
@export var engage_range: float = 12.0
@export var show_world_health_bar: bool = false
@export var body_color: Color = Color(0.55, 0.22, 0.22)
