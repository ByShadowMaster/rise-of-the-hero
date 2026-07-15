class_name EquipmentData
extends ItemData
## Equipable gear with rarity and rolled combat bonuses.

enum EquipmentSlot {
	HELMET,
	CHEST,
	GLOVES,
	BOOTS,
	WEAPON,
	SHIELD,
}

@export var equipment_slot: EquipmentSlot = EquipmentSlot.CHEST
@export var attack_bonus: int = 0
@export var defense_bonus: int = 0
@export var max_health_bonus: int = 0
@export var move_speed_bonus: float = 0.0
@export var attack_cooldown: float = 0.5
@export var block_damage_reduction: float = 0.5
## Distinguishes rolled instances that share a template id.
@export var instance_uid: String = ""


func _init() -> void:
	item_type = ItemType.RELIC
	max_stack = 1


static func slot_label(slot: EquipmentSlot) -> String:
	match slot:
		EquipmentSlot.HELMET:
			return "Helmet"
		EquipmentSlot.CHEST:
			return "Chest Armor"
		EquipmentSlot.GLOVES:
			return "Gloves"
		EquipmentSlot.BOOTS:
			return "Boots"
		EquipmentSlot.WEAPON:
			return "Weapon"
		EquipmentSlot.SHIELD:
			return "Shield"
		_:
			return "Gear"


static func rarity_label(value: ItemRarity) -> String:
	return ItemData.rarity_label(value)


static func rarity_color(value: ItemRarity) -> Color:
	return ItemData.rarity_color(value)


func ensure_instance_uid() -> void:
	if instance_uid.is_empty():
		instance_uid = "%s_%d_%d" % [String(id), Time.get_ticks_usec(), randi()]


func get_stat_summary() -> Dictionary:
	return {
		"attack": attack_bonus,
		"defense": defense_bonus,
		"max_health": max_health_bonus,
		"move_speed": move_speed_bonus,
	}


func to_save_dict() -> Dictionary:
	return {
		"class": "WeaponData" if self is WeaponData else "EquipmentData",
		"id": String(id),
		"display_name": display_name,
		"description": description,
		"sell_value": sell_value,
		"buy_value": buy_value,
		"equipment_slot": int(equipment_slot),
		"rarity": int(rarity),
		"attack_bonus": attack_bonus,
		"defense_bonus": defense_bonus,
		"max_health_bonus": max_health_bonus,
		"move_speed_bonus": move_speed_bonus,
		"attack_cooldown": attack_cooldown,
		"block_damage_reduction": block_damage_reduction,
		"instance_uid": instance_uid,
		"damage": (self as WeaponData).damage if self is WeaponData else attack_bonus,
	}


static func from_save_dict(data: Dictionary) -> EquipmentData:
	if data.is_empty():
		return null
	var class_name_value: String = str(data.get("class", "EquipmentData"))
	var item: EquipmentData
	if class_name_value == "WeaponData":
		item = WeaponData.new()
		(item as WeaponData).damage = int(data.get("damage", data.get("attack_bonus", 1)))
	else:
		item = EquipmentData.new()
	item.id = StringName(str(data.get("id", "equipment")))
	item.display_name = str(data.get("display_name", "Equipment"))
	item.description = str(data.get("description", ""))
	item.sell_value = int(data.get("sell_value", 0))
	item.buy_value = int(data.get("buy_value", 0))
	item.equipment_slot = int(data.get("equipment_slot", EquipmentSlot.CHEST)) as EquipmentSlot
	item.rarity = int(data.get("rarity", ItemRarity.COMMON)) as ItemRarity
	item.attack_bonus = int(data.get("attack_bonus", 0))
	item.defense_bonus = int(data.get("defense_bonus", 0))
	item.max_health_bonus = int(data.get("max_health_bonus", 0))
	item.move_speed_bonus = float(data.get("move_speed_bonus", 0.0))
	item.attack_cooldown = float(data.get("attack_cooldown", 0.5))
	item.block_damage_reduction = float(data.get("block_damage_reduction", 0.5))
	item.instance_uid = str(data.get("instance_uid", ""))
	item.max_stack = 1
	if item is WeaponData:
		item.item_type = ItemType.WEAPON
		item.equipment_slot = EquipmentSlot.WEAPON
		if item.attack_bonus <= 0:
			item.attack_bonus = (item as WeaponData).damage
	else:
		item.item_type = ItemType.RELIC
	item.ensure_instance_uid()
	return item
