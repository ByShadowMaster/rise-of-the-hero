class_name WeaponData
extends EquipmentData
## Weapon-specific equipment. Combat damage uses max(damage, attack_bonus).

@export var damage: int = 1
@export var scene: PackedScene


func _init() -> void:
	item_type = ItemType.WEAPON
	equipment_slot = EquipmentSlot.WEAPON
	max_stack = 1


func get_weapon_damage() -> int:
	return maxi(damage, attack_bonus)


func sync_attack_bonus() -> void:
	if attack_bonus < damage:
		attack_bonus = damage
	elif damage < attack_bonus:
		damage = attack_bonus
