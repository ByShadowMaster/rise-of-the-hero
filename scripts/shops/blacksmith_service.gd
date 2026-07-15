class_name BlacksmithService
extends RefCounted
## Weapon upgrade service used by the village blacksmith.

signal upgrade_succeeded(weapon: WeaponData, cost: int)
signal upgrade_failed(reason: String)

var upgrade_map: Dictionary = {}
var upgrade_costs: Dictionary = {}


func register_upgrade(from_weapon_id: StringName, to_weapon: WeaponData, cost: int) -> void:
	if to_weapon == null:
		return
	upgrade_map[from_weapon_id] = to_weapon
	upgrade_costs[from_weapon_id] = cost


func can_upgrade(weapon_id: StringName) -> bool:
	return upgrade_map.has(weapon_id)


func upgrade(weapon_id: StringName) -> bool:
	if not can_upgrade(weapon_id):
		upgrade_failed.emit("No upgrade available")
		return false
	var cost: int = int(upgrade_costs.get(weapon_id, 0))
	if not InventoryManager.spend_gold(cost):
		upgrade_failed.emit("Not enough gold")
		return false
	var equipped := InventoryManager.equipped_weapon
	var owned_equipped: bool = equipped != null and equipped.id == weapon_id
	var owned_bag: bool = InventoryManager.has_item(weapon_id)
	if not owned_equipped and not owned_bag:
		InventoryManager.add_gold(cost)
		upgrade_failed.emit("Weapon not owned")
		return false
	if owned_equipped:
		InventoryManager.equipped.erase(int(EquipmentData.EquipmentSlot.WEAPON))
		InventoryManager.equipped_weapon = null
	else:
		InventoryManager.remove_item(weapon_id, 1)
	var template: WeaponData = upgrade_map[weapon_id]
	var next_weapon := template.duplicate(true) as WeaponData
	next_weapon.sync_attack_bonus()
	next_weapon.rarity = ItemData.ItemRarity.RARE
	InventoryManager.equip_weapon(next_weapon)
	upgrade_succeeded.emit(next_weapon, cost)
	return true
