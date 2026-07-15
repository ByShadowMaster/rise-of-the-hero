class_name EnemyChaseState
extends EnemyState
## Moves toward the detected player.


func enter() -> void:
	if enemy != null:
		enemy.notify_aggro()


func physics_update(_delta: float) -> void:
	if enemy == null:
		return
	if enemy.has_method("is_action_locked") and enemy.is_action_locked():
		return
	if not enemy.has_player_target():
		state_machine.transition_to(&"Return")
		return
	if enemy.is_player_in_attack_range():
		state_machine.transition_to(&"Attack")
		return
	if not enemy.can_detect_player():
		state_machine.transition_to(&"Return")
		return
	enemy.chase_player(_delta)
