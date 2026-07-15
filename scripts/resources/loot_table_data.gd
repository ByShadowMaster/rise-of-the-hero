class_name LootTableData
extends Resource
## Loot table for enemies, bosses, and chests.
## Supports normal drops, rare rolls, equipment generation, and boss exclusives.

@export var entries: Array[LootEntry] = []
## Separate rare pool — rolled when rare_roll_chance succeeds.
@export var rare_entries: Array[LootEntry] = []
@export var rare_roll_chance: float = 0.1
## Boss-only rewards (skipped for normal enemies).
@export var boss_exclusive_entries: Array[LootEntry] = []
@export var guaranteed_gold_min: int = 0
@export var guaranteed_gold_max: int = 0
## Table-wide chance to append a random equipment piece.
@export var equipment_drop_chance: float = 0.0
@export var equipment_luck: float = 0.0
@export var guarantee_equipment: bool = false


func roll(context: Dictionary = {}) -> Dictionary:
	var is_boss: bool = bool(context.get("is_boss", false))
	var luck: float = float(context.get("luck", 0.0))
	var result_items: Array = []

	_roll_entry_list(entries, result_items, is_boss, false)
	if randf() <= clampf(rare_roll_chance + luck * 0.05, 0.0, 1.0):
		_roll_entry_list(rare_entries, result_items, is_boss, true)
	if is_boss:
		_roll_entry_list(boss_exclusive_entries, result_items, true, true)

	var equip_chance := equipment_drop_chance
	if guarantee_equipment:
		equip_chance = 1.0
	if randf() <= clampf(equip_chance, 0.0, 1.0):
		var gear := EquipmentGenerator.generate_random(equipment_luck + luck)
		result_items.append({
			"item": gear,
			"quantity": 1,
			"weight": 1.0,
			"is_rare": gear.rarity >= ItemData.ItemRarity.RARE,
			"is_equipment": true,
			"boss_exclusive": false,
		})

	var gold: int = 0
	if guaranteed_gold_max >= guaranteed_gold_min:
		gold = randi_range(guaranteed_gold_min, guaranteed_gold_max)
	return {
		"items": result_items,
		"gold": gold,
	}


func _roll_entry_list(
	list: Array[LootEntry],
	result_items: Array,
	is_boss: bool,
	force_rare_flag: bool
) -> void:
	for entry in list:
		if entry == null:
			continue
		if entry.boss_exclusive and not is_boss:
			continue
		if not entry.drop_equipment and entry.item == null:
			continue
		if randf() > clampf(entry.drop_chance, 0.0, 1.0):
			continue
		var rolled_item: ItemData = _resolve_entry_item(entry)
		if rolled_item == null:
			continue
		var quantity: int = 1
		if not entry.drop_equipment:
			quantity = randi_range(entry.min_quantity, maxi(entry.min_quantity, entry.max_quantity))
		result_items.append({
			"item": rolled_item,
			"quantity": quantity,
			"weight": entry.weight,
			"is_rare": force_rare_flag or entry.is_rare_drop or ItemData.get_rarity(rolled_item) >= ItemData.ItemRarity.RARE,
			"is_equipment": entry.drop_equipment or rolled_item is EquipmentData,
			"boss_exclusive": entry.boss_exclusive,
		})


func _resolve_entry_item(entry: LootEntry) -> ItemData:
	if entry.drop_equipment:
		var rarity := EquipmentGenerator.roll_rarity(0.0)
		if entry.forced_rarity >= 0:
			rarity = entry.forced_rarity as ItemData.ItemRarity
		return EquipmentGenerator.generate(entry.equipment_slot, rarity)
	return entry.item
