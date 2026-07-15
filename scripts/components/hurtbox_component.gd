class_name HurtboxComponent
extends Area3D
## Receives damage and forwards it to a HealthComponent.

signal hit_received(info: DamageInfo)

@export var health: HealthComponent
@export var owner_node: Node


func _ready() -> void:
	monitoring = false
	monitorable = true
	if owner_node == null:
		owner_node = get_parent()


func receive_hit(info: DamageInfo) -> void:
	if info == null:
		return
	# Listeners (e.g. player combat) may reduce or cancel damage before it applies.
	hit_received.emit(info)
	if health != null and info.amount > 0:
		health.apply_damage(info)


func get_owner_node() -> Node:
	return owner_node
