extends Node
## Owns the player inventory, gold, equipment slots, and item use.

signal inventory_changed
signal gold_changed(amount: int)
signal weapon_equipped(weapon: WeaponData)
signal equipment_changed
signal item_used(item: ItemData)
signal potion_used(potion: PotionData, heal_amount: int)
signal hotbar_changed

const DEFAULT_CAPACITY: int = 24
const HOTBAR_SIZE: int = 8
const PICKUP_SCENE_PATH: String = "res://scenes/items/item_pickup.tscn"

const EQUIP_SLOTS: Array[EquipmentData.EquipmentSlot] = [
	EquipmentData.EquipmentSlot.HELMET,
	EquipmentData.EquipmentSlot.CHEST,
	EquipmentData.EquipmentSlot.GLOVES,
	EquipmentData.EquipmentSlot.BOOTS,
	EquipmentData.EquipmentSlot.WEAPON,
	EquipmentData.EquipmentSlot.SHIELD,
]

var inventory: Inventory = Inventory.new(DEFAULT_CAPACITY)
var gold: int = 0
var equipped_weapon: WeaponData = null
## slot int -> EquipmentData
var equipped: Dictionary = {}
var item_registry: Dictionary = {}
var hotbar_item_ids: Array[StringName] = []


func _ready() -> void:
	inventory.changed.connect(_on_inventory_changed)
	_ensure_hotbar()
	_clear_equipment()


func register_item(item: ItemData) -> void:
	if item == null or item.id == &"":
		return
	if item is WeaponData:
		var weapon := item as WeaponData
		weapon.equipment_slot = EquipmentData.EquipmentSlot.WEAPON
		weapon.item_type = ItemData.ItemType.WEAPON
		weapon.sync_attack_bonus()
	item_registry[item.id] = item


func get_item(item_id: StringName) -> ItemData:
	return item_registry.get(item_id, null)


func add_item(item: ItemData, quantity: int = 1) -> int:
	if item is WeaponData:
		(item as WeaponData).sync_attack_bonus()
	if item is EquipmentData:
		(item as EquipmentData).ensure_instance_uid()
	return inventory.add_item(item, quantity)


func remove_item(item_id: StringName, quantity: int = 1) -> int:
	return inventory.remove_item(item_id, quantity)


func has_item(item_id: StringName, quantity: int = 1) -> bool:
	return inventory.has_item(item_id, quantity)


func get_slot(index: int) -> InventorySlot:
	if index < 0 or index >= inventory.slots.size():
		return null
	return inventory.slots[index]


func add_gold(amount: int) -> void:
	if amount == 0:
		return
	gold = maxi(0, gold + amount)
	gold_changed.emit(gold)
	EventBus.player_gold_changed.emit(gold)


func spend_gold(amount: int) -> bool:
	if amount < 0 or gold < amount:
		return false
	gold -= amount
	gold_changed.emit(gold)
	EventBus.player_gold_changed.emit(gold)
	return true


func get_equipped(slot: EquipmentData.EquipmentSlot) -> EquipmentData:
	return equipped.get(int(slot)) as EquipmentData


func get_equipment_bonuses() -> Dictionary:
	var attack := 0
	var defense := 0
	var max_health := 0
	var move_speed := 0.0
	for slot in EQUIP_SLOTS:
		var item: EquipmentData = get_equipped(slot)
		if item == null:
			continue
		if item is WeaponData:
			attack += (item as WeaponData).get_weapon_damage()
		else:
			attack += item.attack_bonus
		defense += item.defense_bonus
		max_health += item.max_health_bonus
		move_speed += item.move_speed_bonus
	return {
		"attack": attack,
		"defense": defense,
		"max_health": max_health,
		"move_speed": move_speed,
	}


func equip_weapon(weapon: WeaponData) -> void:
	if weapon == null:
		return
	weapon.sync_attack_bonus()
	weapon.equipment_slot = EquipmentData.EquipmentSlot.WEAPON
	if not _owns_equipment_instance(weapon):
		add_item(weapon, 1)
	_equip_instance(weapon, _find_item_slot_index(weapon))


func equip_weapon_from_slot(slot_index: int) -> bool:
	return equip_from_slot(slot_index)


func equip_from_slot(slot_index: int) -> bool:
	var slot := get_slot(slot_index)
	if slot == null or slot.is_empty() or not (slot.item is EquipmentData):
		return false
	return _equip_instance(slot.item as EquipmentData, slot_index)


func unequip_slot(slot: EquipmentData.EquipmentSlot) -> bool:
	var item: EquipmentData = get_equipped(slot)
	if item == null:
		return false
	equipped.erase(int(slot))
	if slot == EquipmentData.EquipmentSlot.WEAPON:
		equipped_weapon = null
	var leftover := add_item(item, 1)
	if leftover > 0:
		# Bag full — keep equipped.
		equipped[int(slot)] = item
		if item is WeaponData:
			equipped_weapon = item as WeaponData
		return false
	_notify_equipment_changed()
	return true


func use_item_from_slot(slot_index: int) -> bool:
	var slot := get_slot(slot_index)
	if slot == null or slot.is_empty() or slot.item == null:
		return false
	var item: ItemData = slot.item
	if item is EquipmentData:
		return equip_from_slot(slot_index)
	match item.item_type:
		ItemData.ItemType.POTION:
			return _use_potion(item as PotionData)
		ItemData.ItemType.WEAPON:
			return equip_from_slot(slot_index)
		ItemData.ItemType.QUEST, ItemData.ItemType.RELIC:
			return false
		_:
			return false


func can_use_item(item: ItemData) -> bool:
	if item == null:
		return false
	return (
		item.item_type == ItemData.ItemType.POTION
		or item.item_type == ItemData.ItemType.WEAPON
		or item is EquipmentData
	)


func get_item_type_label(item: ItemData) -> String:
	if item == null:
		return ""
	if item is EquipmentData:
		return EquipmentData.slot_label((item as EquipmentData).equipment_slot)
	match item.item_type:
		ItemData.ItemType.WEAPON:
			return "Weapon"
		ItemData.ItemType.POTION:
			return "Potion"
		ItemData.ItemType.QUEST:
			return "Quest"
		ItemData.ItemType.RELIC:
			return "Relic"
		ItemData.ItemType.MATERIAL:
			return "Material"
		_:
			return "Item"


func compare_with_equipped(item: EquipmentData) -> Dictionary:
	if item == null:
		return {}
	var current := get_equipped(item.equipment_slot)
	var cur_stats := {
		"attack": 0,
		"defense": 0,
		"max_health": 0,
		"move_speed": 0.0,
	}
	if current != null:
		if current is WeaponData:
			cur_stats["attack"] = (current as WeaponData).get_weapon_damage()
		else:
			cur_stats["attack"] = current.attack_bonus
		cur_stats["defense"] = current.defense_bonus
		cur_stats["max_health"] = current.max_health_bonus
		cur_stats["move_speed"] = current.move_speed_bonus
	var new_attack := item.attack_bonus
	if item is WeaponData:
		new_attack = (item as WeaponData).get_weapon_damage()
	return {
		"attack": {"current": cur_stats["attack"], "next": new_attack, "delta": new_attack - int(cur_stats["attack"])},
		"defense": {
			"current": cur_stats["defense"],
			"next": item.defense_bonus,
			"delta": item.defense_bonus - int(cur_stats["defense"]),
		},
		"max_health": {
			"current": cur_stats["max_health"],
			"next": item.max_health_bonus,
			"delta": item.max_health_bonus - int(cur_stats["max_health"]),
		},
		"move_speed": {
			"current": cur_stats["move_speed"],
			"next": item.move_speed_bonus,
			"delta": item.move_speed_bonus - float(cur_stats["move_speed"]),
		},
	}


func swap_bag_slots(from_index: int, to_index: int) -> bool:
	return inventory.move_or_merge(from_index, to_index)


func try_equip_to_slot(bag_index: int, target_slot: EquipmentData.EquipmentSlot) -> bool:
	var slot := get_slot(bag_index)
	if slot == null or slot.is_empty() or not (slot.item is EquipmentData):
		return false
	var gear := slot.item as EquipmentData
	if gear.equipment_slot != target_slot:
		return false
	return equip_from_slot(bag_index)


func try_unequip_to_bag_index(equip_slot: EquipmentData.EquipmentSlot, bag_index: int) -> bool:
	var item: EquipmentData = get_equipped(equip_slot)
	if item == null:
		return false
	var bag_slot := get_slot(bag_index)
	if bag_slot == null:
		return false
	if bag_slot.is_empty():
		equipped.erase(int(equip_slot))
		if equip_slot == EquipmentData.EquipmentSlot.WEAPON:
			equipped_weapon = null
		bag_slot.item = item
		bag_slot.quantity = 1
		inventory.changed.emit()
		_notify_equipment_changed()
		return true
	# Occupied: if target is matching gear, swap; else fail and use normal unequip into free space.
	if bag_slot.item is EquipmentData:
		var other := bag_slot.item as EquipmentData
		if other.equipment_slot == equip_slot:
			equipped[int(equip_slot)] = other
			if other is WeaponData:
				equipped_weapon = other as WeaponData
			else:
				if equip_slot == EquipmentData.EquipmentSlot.WEAPON:
					equipped_weapon = null
			bag_slot.item = item
			bag_slot.quantity = 1
			inventory.changed.emit()
			_notify_equipment_changed()
			return true
	return unequip_slot(equip_slot)


func _ensure_hotbar() -> void:
	while hotbar_item_ids.size() < HOTBAR_SIZE:
		hotbar_item_ids.append(&"")
	if hotbar_item_ids.size() > HOTBAR_SIZE:
		hotbar_item_ids.resize(HOTBAR_SIZE)


func get_hotbar_item_id(index: int) -> StringName:
	_ensure_hotbar()
	if index < 0 or index >= HOTBAR_SIZE:
		return &""
	return hotbar_item_ids[index]


func set_hotbar_slot(index: int, item_id: StringName) -> void:
	_ensure_hotbar()
	if index < 0 or index >= HOTBAR_SIZE:
		return
	hotbar_item_ids[index] = item_id
	hotbar_changed.emit()


func assign_item_to_hotbar(item: ItemData, preferred_index: int = -1) -> int:
	if item == null:
		return -1
	_ensure_hotbar()
	for i in HOTBAR_SIZE:
		if hotbar_item_ids[i] == item.id:
			hotbar_changed.emit()
			return i
	var target: int = preferred_index
	if target < 0 or target >= HOTBAR_SIZE:
		target = -1
		for i in HOTBAR_SIZE:
			if hotbar_item_ids[i] == &"":
				target = i
				break
	if target < 0:
		target = 0
	hotbar_item_ids[target] = item.id
	hotbar_changed.emit()
	return target


func use_hotbar_slot(index: int) -> bool:
	var item_id: StringName = get_hotbar_item_id(index)
	if item_id == &"":
		return false
	if not has_item(item_id):
		set_hotbar_slot(index, &"")
		return false
	for i in inventory.slots.size():
		var slot := inventory.slots[i]
		if slot.is_empty() or slot.item == null:
			continue
		if slot.item.id == item_id:
			return use_item_from_slot(i)
	return false


func spawn_world_pickup(parent: Node, world_position: Vector3, item: ItemData = null, quantity: int = 1, gold_amount: int = 0) -> Node:
	var packed: PackedScene = load(PICKUP_SCENE_PATH) as PackedScene
	if packed == null or parent == null:
		return null
	var pickup: Node = packed.instantiate()
	parent.add_child(pickup)
	if pickup is ItemPickup:
		var item_pickup := pickup as ItemPickup
		item_pickup.setup(item, quantity, gold_amount)
		item_pickup.global_position = world_position
	elif pickup is Node3D:
		(pickup as Node3D).global_position = world_position
	return pickup


func write_to_save_data(data: SaveData) -> void:
	data.gold = gold
	data.equipped_weapon_id = equipped_weapon.id if equipped_weapon else &""
	data.inventory_slots = inventory.to_save_array()
	data.equipped_items.clear()
	for slot in EQUIP_SLOTS:
		var item := get_equipped(slot)
		if item != null:
			data.equipped_items.append(item.to_save_dict())
	_ensure_hotbar()
	data.hotbar_item_ids.clear()
	for item_id in hotbar_item_ids:
		data.hotbar_item_ids.append(item_id)


func apply_save_data(data: SaveData) -> void:
	gold = data.gold
	inventory.clear()
	_clear_equipment()
	for slot_data in data.inventory_slots:
		if typeof(slot_data) != TYPE_DICTIONARY:
			continue
		var restored := InventorySlot.from_dictionary(slot_data, get_item)
		if restored.item != null and restored.quantity > 0:
			inventory.add_item(restored.item, restored.quantity)
	if not data.equipped_items.is_empty():
		for entry in data.equipped_items:
			if typeof(entry) != TYPE_DICTIONARY:
				continue
			var item := EquipmentData.from_save_dict(entry)
			if item != null:
				equipped[int(item.equipment_slot)] = item
				if item is WeaponData:
					equipped_weapon = item as WeaponData
	elif data.equipped_weapon_id != &"":
		var legacy := get_item(data.equipped_weapon_id) as WeaponData
		if legacy != null:
			var weapon := legacy.duplicate(true) as WeaponData
			weapon.sync_attack_bonus()
			equipped[int(EquipmentData.EquipmentSlot.WEAPON)] = weapon
			equipped_weapon = weapon
	_ensure_hotbar()
	hotbar_item_ids.clear()
	for item_id in data.hotbar_item_ids:
		hotbar_item_ids.append(item_id)
	_ensure_hotbar()
	gold_changed.emit(gold)
	EventBus.player_gold_changed.emit(gold)
	if equipped_weapon != null:
		weapon_equipped.emit(equipped_weapon)
	inventory_changed.emit()
	hotbar_changed.emit()
	_notify_equipment_changed()


func _equip_instance(item: EquipmentData, bag_slot_index: int = -1) -> bool:
	if item == null:
		return false
	if item is WeaponData:
		(item as WeaponData).sync_attack_bonus()
	item.ensure_instance_uid()
	var slot := item.equipment_slot
	var previous: EquipmentData = get_equipped(slot)
	if bag_slot_index >= 0:
		var bag_slot := get_slot(bag_slot_index)
		if bag_slot != null and bag_slot.item == item:
			bag_slot.item = null
			bag_slot.quantity = 0
			inventory.changed.emit()
		elif _owns_equipment_instance(item):
			_remove_equipment_instance(item)
	elif _owns_equipment_instance(item):
		_remove_equipment_instance(item)
	equipped[int(slot)] = item
	if item is WeaponData:
		equipped_weapon = item as WeaponData
		weapon_equipped.emit(equipped_weapon)
	elif slot == EquipmentData.EquipmentSlot.WEAPON:
		equipped_weapon = null
	if previous != null and previous != item:
		add_item(previous, 1)
	_notify_equipment_changed()
	return true


func _owns_equipment_instance(item: EquipmentData) -> bool:
	return _find_item_slot_index(item) >= 0


func _find_item_slot_index(item: ItemData) -> int:
	if item == null:
		return -1
	for i in inventory.slots.size():
		var slot := inventory.slots[i]
		if slot.is_empty() or slot.item == null:
			continue
		if slot.item == item:
			return i
		if item is EquipmentData and slot.item is EquipmentData:
			var a := item as EquipmentData
			var b := slot.item as EquipmentData
			if not a.instance_uid.is_empty() and a.instance_uid == b.instance_uid:
				return i
	return -1


func _remove_equipment_instance(item: EquipmentData) -> void:
	var index := _find_item_slot_index(item)
	if index < 0:
		return
	var slot := inventory.slots[index]
	slot.item = null
	slot.quantity = 0
	inventory.changed.emit()


func _clear_equipment() -> void:
	equipped.clear()
	equipped_weapon = null


func _notify_equipment_changed() -> void:
	equipment_changed.emit()
	_apply_equipment_to_player()


func _apply_equipment_to_player() -> void:
	var player := _get_player()
	if player == null or player.stats == null:
		return
	var previous_max: int = player.stats.max_health
	player.stats.recompute_effective_stats(get_equipment_bonuses())
	if player.health != null:
		player.health.set_max_health(player.stats.max_health, false)
		if player.stats.max_health > previous_max:
			player.health.heal(player.stats.max_health - previous_max)
		player.health.defense = player.stats.defense
	player._sync_weapon_damage()


func _use_potion(potion: PotionData) -> bool:
	if potion == null:
		return false
	if not has_item(potion.id):
		return false
	var player := _get_player()
	if player == null or player.health == null:
		return false
	match potion.potion_effect:
		PotionData.PotionEffect.HEAL:
			var healed: int = player.health.heal(potion.effect_value)
			if healed <= 0 and player.health.current_health >= player.health.max_health:
				return false
			remove_item(potion.id, 1)
			item_used.emit(potion)
			potion_used.emit(potion, healed)
			return true
		PotionData.PotionEffect.BUFF_ATTACK:
			player.stats.base_attack += potion.effect_value
			player.stats.recompute_effective_stats(get_equipment_bonuses())
			remove_item(potion.id, 1)
			item_used.emit(potion)
			return true
		PotionData.PotionEffect.BUFF_DEFENSE:
			player.stats.base_defense += potion.effect_value
			player.stats.recompute_effective_stats(get_equipment_bonuses())
			player.health.defense = player.stats.defense
			remove_item(potion.id, 1)
			item_used.emit(potion)
			return true
	return false


func _get_player() -> PlayerController:
	var tree := get_tree()
	if tree == null:
		return null
	for node in tree.get_nodes_in_group("player"):
		if node is PlayerController:
			return node as PlayerController
	return null


func _on_inventory_changed() -> void:
	_prune_empty_hotbar()
	inventory_changed.emit()
	hotbar_changed.emit()


func _prune_empty_hotbar() -> void:
	_ensure_hotbar()
	for i in HOTBAR_SIZE:
		var item_id: StringName = hotbar_item_ids[i]
		if item_id != &"" and not has_item(item_id):
			hotbar_item_ids[i] = &""
