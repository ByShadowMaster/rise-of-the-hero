class_name SpawnPoint
extends Marker3D
## Marks a player or enemy spawn location.

@export var spawn_id: StringName = &""
@export var is_player_spawn: bool = false
@export var enemy_data: EnemyData
@export var auto_spawn: bool = false


func _ready() -> void:
	if is_player_spawn:
		add_to_group("player_spawn")
		add_to_group("village_spawn")
	elif enemy_data != null:
		add_to_group("enemy_spawn")
	if auto_spawn and not is_player_spawn:
		call_deferred("_auto_spawn")


func _auto_spawn() -> void:
	var parent := get_parent()
	if parent != null:
		spawn_enemy(parent)


func spawn_enemy(parent: Node) -> Node:
	if enemy_data == null or enemy_data.scene == null or parent == null:
		return null
	var instance: Node = enemy_data.scene.instantiate()
	if instance is BossBase and enemy_data is BossData:
		(instance as BossBase).boss_data = enemy_data as BossData
		(instance as BossBase).enemy_data = enemy_data
	elif instance is EnemyBase:
		(instance as EnemyBase).enemy_data = enemy_data
	parent.add_child(instance)
	if instance is Node3D:
		(instance as Node3D).global_position = global_position
		(instance as Node3D).global_rotation = global_rotation
	return instance
