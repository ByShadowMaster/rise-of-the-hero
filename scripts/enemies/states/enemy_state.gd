class_name EnemyState
extends Node
## Base state for enemy AI state machine.

var enemy: EnemyBase
var state_machine: EnemyAIStateMachine


func enter() -> void:
	pass


func exit() -> void:
	pass


func update(_delta: float) -> void:
	pass


func physics_update(_delta: float) -> void:
	pass
