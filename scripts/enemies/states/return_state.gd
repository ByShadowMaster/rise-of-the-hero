class_name EnemyReturnState
extends EnemyState
## Returns to the spawn/home position after losing the player.


func enter() -> void:
	if enemy != null:
		enemy.clear_aggro()


func physics_update(_delta: float) -> void:
	if enemy == null:
		return
	if enemy.can_detect_player():
		state_machine.transition_to(&"Chase")
		return
	if enemy.has_returned_home():
		state_machine.transition_to(&"Idle")
		return
	enemy.return_home(_delta)
