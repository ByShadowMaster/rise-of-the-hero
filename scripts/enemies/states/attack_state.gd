class_name EnemyAttackState
extends EnemyState
## Stops and swings while the player remains in melee range.


func enter() -> void:
	if enemy == null:
		return
	if enemy.has_method("is_action_locked") and enemy.is_action_locked():
		return
	enemy.velocity = Vector3.ZERO
	enemy.face_player()
	enemy.perform_attack()


func physics_update(_delta: float) -> void:
	if enemy == null:
		return
	if enemy.has_method("is_action_locked") and enemy.is_action_locked():
		return
	enemy.velocity.x = 0.0
	enemy.velocity.z = 0.0
	enemy.face_player()
	if not enemy.has_player_target():
		state_machine.transition_to(&"Return")
		return
	if not enemy.is_player_in_attack_range():
		state_machine.transition_to(&"Chase")
		return
	if enemy.is_attack_ready():
		enemy.perform_attack()
