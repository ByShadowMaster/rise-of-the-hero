class_name EquipmentGenerator
extends RefCounted
## Rolls equipment stats inside authored rarity ranges (not infinite loot gen).

const SLOT_NAMES := {
	EquipmentData.EquipmentSlot.HELMET: ["Hood", "Helm", "Crown", "Circlet"],
	EquipmentData.EquipmentSlot.CHEST: ["Vest", "Cuirass", "Plate", "Mantle"],
	EquipmentData.EquipmentSlot.GLOVES: ["Wraps", "Gauntlets", "Grips", "Gloves"],
	EquipmentData.EquipmentSlot.BOOTS: ["Soles", "Boots", "Greaves", "Treads"],
	EquipmentData.EquipmentSlot.WEAPON: ["Blade", "Sword", "Cleaver", "Saber"],
	EquipmentData.EquipmentSlot.SHIELD: ["Buckler", "Shield", "Aegis", "Guard"],
}

const RARITY_PREFIX := {
	ItemData.ItemRarity.COMMON: ["Worn", "Simple", "Plain", "Travel"],
	ItemData.ItemRarity.RARE: ["Fine", "Keen", "Sturdy", "Tempered"],
	ItemData.ItemRarity.EPIC: ["Rune", "Heroic", "Arcane", "Champion"],
	ItemData.ItemRarity.LEGENDARY: ["Mythic", "Elder", "Solar", "Eternal"],
}

## attack, defense, max_health, move_speed, sell_mult — min/max inclusive.
const RARITY_RANGES := {
	ItemData.ItemRarity.COMMON: {
		"attack": Vector2i(0, 2),
		"defense": Vector2i(0, 2),
		"max_health": Vector2i(0, 8),
		"move_speed": Vector2(0.0, 0.1),
		"sell_mult": Vector2(8, 16),
	},
	ItemData.ItemRarity.RARE: {
		"attack": Vector2i(2, 5),
		"defense": Vector2i(2, 5),
		"max_health": Vector2i(8, 18),
		"move_speed": Vector2(0.05, 0.2),
		"sell_mult": Vector2(20, 40),
	},
	ItemData.ItemRarity.EPIC: {
		"attack": Vector2i(5, 10),
		"defense": Vector2i(5, 10),
		"max_health": Vector2i(18, 35),
		"move_speed": Vector2(0.15, 0.35),
		"sell_mult": Vector2(50, 90),
	},
	ItemData.ItemRarity.LEGENDARY: {
		"attack": Vector2i(10, 18),
		"defense": Vector2i(10, 16),
		"max_health": Vector2i(35, 60),
		"move_speed": Vector2(0.25, 0.5),
		"sell_mult": Vector2(120, 220),
	},
}


static func roll_rarity(luck: float = 0.0) -> ItemData.ItemRarity:
	var roll := randf() - clampf(luck, 0.0, 0.35)
	if roll < 0.55:
		return ItemData.ItemRarity.COMMON
	if roll < 0.82:
		return ItemData.ItemRarity.RARE
	if roll < 0.96:
		return ItemData.ItemRarity.EPIC
	return ItemData.ItemRarity.LEGENDARY


static func generate(
	slot: EquipmentData.EquipmentSlot,
	rarity: ItemData.ItemRarity = ItemData.ItemRarity.COMMON
) -> EquipmentData:
	var ranges: Dictionary = RARITY_RANGES[rarity]
	var item: EquipmentData
	if slot == EquipmentData.EquipmentSlot.WEAPON:
		item = WeaponData.new()
	else:
		item = EquipmentData.new()
		item.item_type = ItemData.ItemType.RELIC
	item.equipment_slot = slot
	item.rarity = rarity
	item.max_stack = 1
	_roll_stats_for_slot(item, slot, ranges)
	item.display_name = _make_name(slot, rarity)
	item.id = StringName(
		"%s_%s_%d" % [
			EquipmentData.slot_label(slot).to_lower().replace(" ", "_"),
			EquipmentData.rarity_label(rarity).to_lower(),
			randi() % 100000,
		]
	)
	item.description = "%s %s with rolled attributes." % [
		EquipmentData.rarity_label(rarity),
		EquipmentData.slot_label(slot),
	]
	var sell_range: Vector2 = ranges["sell_mult"]
	item.sell_value = randi_range(int(sell_range.x), int(sell_range.y))
	item.buy_value = item.sell_value * 3
	item.ensure_instance_uid()
	if item is WeaponData:
		var weapon := item as WeaponData
		weapon.damage = maxi(item.attack_bonus, 1)
		weapon.sync_attack_bonus()
		weapon.attack_cooldown = _weapon_cooldown(rarity)
	if slot == EquipmentData.EquipmentSlot.SHIELD:
		item.block_damage_reduction = _shield_block(rarity)
	return item


static func generate_random(luck: float = 0.0) -> EquipmentData:
	var slots: Array = [
		EquipmentData.EquipmentSlot.HELMET,
		EquipmentData.EquipmentSlot.CHEST,
		EquipmentData.EquipmentSlot.GLOVES,
		EquipmentData.EquipmentSlot.BOOTS,
		EquipmentData.EquipmentSlot.WEAPON,
		EquipmentData.EquipmentSlot.SHIELD,
	]
	var slot: EquipmentData.EquipmentSlot = slots[randi() % slots.size()]
	return generate(slot, roll_rarity(luck))


static func _roll_stats_for_slot(item: EquipmentData, slot: EquipmentData.EquipmentSlot, ranges: Dictionary) -> void:
	var atk_r: Vector2i = ranges["attack"]
	var def_r: Vector2i = ranges["defense"]
	var hp_r: Vector2i = ranges["max_health"]
	var spd_r: Vector2 = ranges["move_speed"]
	match slot:
		EquipmentData.EquipmentSlot.WEAPON:
			item.attack_bonus = randi_range(maxi(atk_r.x, 1), atk_r.y + 2)
			item.defense_bonus = 0
			item.max_health_bonus = randi_range(0, maxi(hp_r.x / 2, 0))
			item.move_speed_bonus = 0.0
		EquipmentData.EquipmentSlot.SHIELD:
			item.attack_bonus = 0
			item.defense_bonus = randi_range(maxi(def_r.x, 1), def_r.y + 2)
			item.max_health_bonus = randi_range(hp_r.x, hp_r.y)
			item.move_speed_bonus = 0.0
		EquipmentData.EquipmentSlot.HELMET:
			item.attack_bonus = randi_range(0, atk_r.y / 2)
			item.defense_bonus = randi_range(def_r.x, def_r.y)
			item.max_health_bonus = randi_range(hp_r.x, hp_r.y)
			item.move_speed_bonus = 0.0
		EquipmentData.EquipmentSlot.CHEST:
			item.attack_bonus = randi_range(0, atk_r.y / 2)
			item.defense_bonus = randi_range(maxi(def_r.x, 1), def_r.y + 1)
			item.max_health_bonus = randi_range(hp_r.x, hp_r.y + 6)
			item.move_speed_bonus = 0.0
		EquipmentData.EquipmentSlot.GLOVES:
			item.attack_bonus = randi_range(atk_r.x, atk_r.y)
			item.defense_bonus = randi_range(0, def_r.y / 2)
			item.max_health_bonus = randi_range(0, hp_r.y / 2)
			item.move_speed_bonus = randf_range(0.0, spd_r.y * 0.5)
		EquipmentData.EquipmentSlot.BOOTS:
			item.attack_bonus = 0
			item.defense_bonus = randi_range(0, def_r.y / 2)
			item.max_health_bonus = randi_range(0, hp_r.y / 2)
			item.move_speed_bonus = randf_range(spd_r.x, spd_r.y)
		_:
			item.attack_bonus = randi_range(atk_r.x, atk_r.y)
			item.defense_bonus = randi_range(def_r.x, def_r.y)
			item.max_health_bonus = randi_range(hp_r.x, hp_r.y)
			item.move_speed_bonus = randf_range(spd_r.x, spd_r.y)


static func _make_name(slot: EquipmentData.EquipmentSlot, rarity: ItemData.ItemRarity) -> String:
	var prefixes: Array = RARITY_PREFIX[rarity]
	var names: Array = SLOT_NAMES[slot]
	return "%s %s" % [prefixes[randi() % prefixes.size()], names[randi() % names.size()]]


static func _weapon_cooldown(rarity: ItemData.ItemRarity) -> float:
	match rarity:
		ItemData.ItemRarity.COMMON:
			return randf_range(0.48, 0.55)
		ItemData.ItemRarity.RARE:
			return randf_range(0.42, 0.5)
		ItemData.ItemRarity.EPIC:
			return randf_range(0.36, 0.45)
		ItemData.ItemRarity.LEGENDARY:
			return randf_range(0.3, 0.4)
		_:
			return 0.5


static func _shield_block(rarity: ItemData.ItemRarity) -> float:
	match rarity:
		ItemData.ItemRarity.COMMON:
			return 0.45
		ItemData.ItemRarity.RARE:
			return 0.55
		ItemData.ItemRarity.EPIC:
			return 0.65
		ItemData.ItemRarity.LEGENDARY:
			return 0.75
		_:
			return 0.5
