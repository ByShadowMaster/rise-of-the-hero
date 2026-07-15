class_name LootEntry
extends Resource
## Single entry inside a loot table (item, rare, or equipment roll).

@export var item: ItemData
@export var weight: float = 1.0
@export var min_quantity: int = 1
@export var max_quantity: int = 1
@export var drop_chance: float = 1.0
## Marks this entry as a rare drop (shown with rare emphasis in UI).
@export var is_rare_drop: bool = false
## Boss-only entry; ignored unless the table rolls with is_boss context.
@export var boss_exclusive: bool = false
## When true, rolls generated equipment instead of a fixed item.
@export var drop_equipment: bool = false
@export var equipment_slot: EquipmentData.EquipmentSlot = EquipmentData.EquipmentSlot.CHEST
## -1 = roll rarity from luck; otherwise forces ItemData.ItemRarity.
@export var forced_rarity: int = -1
