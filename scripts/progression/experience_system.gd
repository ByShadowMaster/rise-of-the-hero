class_name ExperienceSystem
extends Node
## Bridges enemy deaths into player experience and gold rewards.

@export var player_stats_path: NodePath

var _player_stats: PlayerStats


func _ready() -> void:
	if player_stats_path != NodePath():
		_player_stats = get_node_or_null(player_stats_path) as PlayerStats
	if _player_stats == null and get_parent() != null:
		_player_stats = get_parent().get_node_or_null("PlayerStats") as PlayerStats
	EventBus.enemy_died.connect(_on_enemy_died)


func _on_enemy_died(enemy: Node, _enemy_id: StringName) -> void:
	if _player_stats == null:
		return
	if enemy is EnemyBase:
		var enemy_base := enemy as EnemyBase
		if enemy_base.enemy_data == null:
			return
		_player_stats.add_experience(enemy_base.enemy_data.experience_reward)
		# Kill gold comes only from enemy_data. Loot-table gold is for chests/pickups only.
		var gold: int = CombatResolver.roll_gold(
			enemy_base.enemy_data.gold_reward_min,
			enemy_base.enemy_data.gold_reward_max
		)
		if gold > 0:
			InventoryManager.add_gold(gold)
