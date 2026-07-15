class_name InventorySlot
extends RefCounted
## Runtime inventory slot holding an item and quantity.

var item: ItemData = null
var quantity: int = 0


func is_empty() -> bool:
	return item == null or quantity <= 0


func can_stack(other: ItemData) -> bool:
	if is_empty() or other == null or item == null:
		return false
	if item is EquipmentData or other is EquipmentData:
		return false
	return item.id == other.id and quantity < item.max_stack


func to_dictionary() -> Dictionary:
	var data := {
		"item_id": String(item.id) if item else "",
		"quantity": quantity,
	}
	if item is EquipmentData:
		data["equipment"] = (item as EquipmentData).to_save_dict()
	return data


static func from_dictionary(data: Dictionary, item_lookup: Callable) -> InventorySlot:
	var slot := InventorySlot.new()
	var item_id: String = str(data.get("item_id", ""))
	if item_id.is_empty():
		return slot
	if data.has("equipment") and typeof(data["equipment"]) == TYPE_DICTIONARY:
		slot.item = EquipmentData.from_save_dict(data["equipment"] as Dictionary)
	else:
		slot.item = item_lookup.call(StringName(item_id))
	slot.quantity = int(data.get("quantity", 0))
	return slot
