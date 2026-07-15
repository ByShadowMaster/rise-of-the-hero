class_name Inventory
extends RefCounted
## Runtime inventory container used by the player and managers.

signal changed
signal item_added(item: ItemData, quantity: int)
signal item_removed(item: ItemData, quantity: int)

var slots: Array[InventorySlot] = []
var capacity: int = 20


func _init(p_capacity: int = 20) -> void:
	capacity = p_capacity
	slots.clear()
	for _i in capacity:
		slots.append(InventorySlot.new())


func add_item(item: ItemData, quantity: int = 1) -> int:
	if item == null or quantity <= 0:
		return quantity
	var remaining: int = quantity
	for slot in slots:
		if slot.can_stack(item):
			var space: int = item.max_stack - slot.quantity
			var added: int = mini(space, remaining)
			slot.quantity += added
			remaining -= added
			if remaining <= 0:
				break
	for slot in slots:
		if remaining <= 0:
			break
		if slot.is_empty():
			slot.item = item
			var added: int = mini(item.max_stack, remaining)
			slot.quantity = added
			remaining -= added
	var accepted: int = quantity - remaining
	if accepted > 0:
		item_added.emit(item, accepted)
		changed.emit()
	return remaining


func remove_item(item_id: StringName, quantity: int = 1) -> int:
	if quantity <= 0:
		return 0
	var remaining: int = quantity
	var removed_item: ItemData = null
	for i in range(slots.size() - 1, -1, -1):
		var slot: InventorySlot = slots[i]
		if slot.is_empty() or slot.item.id != item_id:
			continue
		removed_item = slot.item
		var take: int = mini(slot.quantity, remaining)
		slot.quantity -= take
		remaining -= take
		if slot.quantity <= 0:
			slot.item = null
			slot.quantity = 0
		if remaining <= 0:
			break
	var removed: int = quantity - remaining
	if removed > 0 and removed_item != null:
		item_removed.emit(removed_item, removed)
		changed.emit()
	return removed


func get_quantity(item_id: StringName) -> int:
	var total: int = 0
	for slot in slots:
		if not slot.is_empty() and slot.item.id == item_id:
			total += slot.quantity
	return total


func has_item(item_id: StringName, quantity: int = 1) -> bool:
	return get_quantity(item_id) >= quantity


func clear() -> void:
	for slot in slots:
		slot.item = null
		slot.quantity = 0
	changed.emit()


func to_save_array() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for slot in slots:
		result.append(slot.to_dictionary())
	return result
