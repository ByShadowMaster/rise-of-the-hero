class_name ItemData
extends Resource
## Data definition for any inventory item.

enum ItemType {
	WEAPON,
	POTION,
	QUEST,
	RELIC,
	MATERIAL,
	MISC,
}

enum ItemRarity {
	COMMON,
	RARE,
	EPIC,
	LEGENDARY,
}

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var item_type: ItemType = ItemType.MISC
@export var rarity: ItemRarity = ItemRarity.COMMON
@export var icon: Texture2D
@export var max_stack: int = 1
@export var sell_value: int = 0
@export var buy_value: int = 0
@export var is_unique: bool = false


static func rarity_label(value: ItemRarity) -> String:
	match value:
		ItemRarity.COMMON:
			return "Common"
		ItemRarity.RARE:
			return "Rare"
		ItemRarity.EPIC:
			return "Epic"
		ItemRarity.LEGENDARY:
			return "Legendary"
		_:
			return "Common"


static func rarity_color(value: ItemRarity) -> Color:
	match value:
		ItemRarity.COMMON:
			return Color(0.78, 0.78, 0.74)
		ItemRarity.RARE:
			return Color(0.35, 0.55, 0.95)
		ItemRarity.EPIC:
			return Color(0.72, 0.35, 0.9)
		ItemRarity.LEGENDARY:
			return Color(0.95, 0.7, 0.2)
		_:
			return Color(0.78, 0.78, 0.74)


static func get_rarity(item: ItemData) -> ItemRarity:
	if item == null:
		return ItemRarity.COMMON
	return item.rarity


static func get_rarity_color(item: ItemData) -> Color:
	return rarity_color(get_rarity(item))
