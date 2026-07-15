class_name EnemyPatrolState
extends EnemyState
## Walks between patrol points.


func enter() -> void:
	if enemy:
		enemy.begin_patrol()


func physics_update(_delta: float) -> void:
	if enemy == null:
		return
	if enemy.can_detect_player():
		state_machine.transition_to(&"Chase")
		return
	enemy.patrol(_delta)
