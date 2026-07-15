class_name EnemyAIStateMachine
extends Node
## Switches between Idle → Patrol → Chase → Attack → Return.

signal state_changed(state_name: StringName)

@export var initial_state: NodePath

var enemy: EnemyBase
var current_state: EnemyState
var states: Dictionary = {}


func _ready() -> void:
	enemy = get_parent() as EnemyBase
	for child in get_children():
		if child is EnemyState:
			var state := child as EnemyState
			state.enemy = enemy
			state.state_machine = self
			states[StringName(state.name)] = state
	if initial_state != NodePath():
		var start := get_node_or_null(initial_state) as EnemyState
		if start != null:
			transition_to(StringName(start.name))


func _process(delta: float) -> void:
	if current_state:
		current_state.update(delta)


func _physics_process(delta: float) -> void:
	if current_state:
		current_state.physics_update(delta)


func transition_to(state_name: StringName) -> void:
	if not states.has(state_name):
		return
	if current_state != null and StringName(current_state.name) == state_name:
		return
	if current_state:
		current_state.exit()
	current_state = states[state_name]
	current_state.enter()
	state_changed.emit(state_name)
