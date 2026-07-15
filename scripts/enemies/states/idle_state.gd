class_name EnemyIdleState
extends EnemyState
## Stands still and watches for the player.


func enter() -> void:
	if enemy:
		enemy.velocity = Vector3.ZERO
		enemy.clear_aggro()


func update(_delta: float) -> void:
	if enemy == null:
		return
	if enemy.can_detect_player():
		state_machine.transition_to(&"Chase")
