class_name LootDropComponent
extends Node
## Rolls a loot table and spawns world pickups.

signal loot_rolled(items: Array, gold: int)

@export var loot_table: LootTableData
@export var spawn_parent_path: NodePath
@export var pickup_scene: PackedScene


func drop_loot(world_position: Vector3, context: Dictionary = {}) -> void:
	if loot_table == null:
		return
	var result: Dictionary = loot_table.roll(context)
	var items: Array = result.get("items", [])
	var gold: int = int(result.get("gold", 0))
	loot_rolled.emit(items, gold)
	var parent: Node = get_node_or_null(spawn_parent_path)
	if parent == null:
		parent = get_tree().current_scene
	if parent == null:
		return
	var offset_index: int = 0
	if gold > 0:
		_spawn_pickup(parent, world_position + Vector3(0.0, 0.4, 0.0), null, 0, gold)
		offset_index += 1
	for entry in items:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var item: ItemData = entry.get("item") as ItemData
		var quantity: int = int(entry.get("quantity", 1))
		if item == null or quantity <= 0:
			continue
		var offset := Vector3(sin(offset_index) * 0.4, 0.4, cos(offset_index) * 0.4)
		_spawn_pickup(parent, world_position + offset, item, quantity, 0)
		offset_index += 1


func _spawn_pickup(parent: Node, world_position: Vector3, item: ItemData, quantity: int, gold_amount: int) -> void:
	if pickup_scene != null:
		var node: Node = pickup_scene.instantiate()
		parent.add_child(node)
		if node is ItemPickup:
			(node as ItemPickup).setup(item, quantity, gold_amount)
		if node is Node3D:
			(node as Node3D).global_position = world_position
		return
	InventoryManager.spawn_world_pickup(parent, world_position, item, quantity, gold_amount)
