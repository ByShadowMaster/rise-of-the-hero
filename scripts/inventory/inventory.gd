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


func swap_slots(a: int, b: int) -> bool:
	if a < 0 or b < 0 or a >= slots.size() or b >= slots.size() or a == b:
		return false
	var slot_a: InventorySlot = slots[a]
	var slot_b: InventorySlot = slots[b]
	var item_a: ItemData = slot_a.item
	var qty_a: int = slot_a.quantity
	slot_a.item = slot_b.item
	slot_a.quantity = slot_b.quantity
	slot_b.item = item_a
	slot_b.quantity = qty_a
	changed.emit()
	return true


func move_or_merge(from_index: int, to_index: int) -> bool:
	if from_index < 0 or to_index < 0 or from_index >= slots.size() or to_index >= slots.size():
		return false
	if from_index == to_index:
		return false
	var from_slot: InventorySlot = slots[from_index]
	var to_slot: InventorySlot = slots[to_index]
	if from_slot.is_empty():
		return false
	if to_slot.is_empty():
		to_slot.item = from_slot.item
		to_slot.quantity = from_slot.quantity
		from_slot.item = null
		from_slot.quantity = 0
		changed.emit()
		return true
	if to_slot.can_stack(from_slot.item):
		var space: int = to_slot.item.max_stack - to_slot.quantity
		var moved: int = mini(space, from_slot.quantity)
		to_slot.quantity += moved
		from_slot.quantity -= moved
		if from_slot.quantity <= 0:
			from_slot.item = null
			from_slot.quantity = 0
		changed.emit()
		return true
	return swap_slots(from_index, to_index)


func to_save_array() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for slot in slots:
		result.append(slot.to_dictionary())
	return result
