class_name CraftingRecipeData
extends Resource
## Data-driven crafting recipe. Add new .tres under data/recipes/ to expand.

enum Station {
	BLACKSMITH_FORGE,
	ALCHEMY_TABLE,
}

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var station: Station = Station.BLACKSMITH_FORGE
@export var ingredients: Array[CraftingIngredientData] = []
@export var result_item: ItemData
@export var result_quantity: int = 1
@export var result_item_id: StringName = &""
@export var gold_cost: int = 0


static func station_label(value: Station) -> String:
	match value:
		Station.BLACKSMITH_FORGE:
			return "Blacksmith Forge"
		Station.ALCHEMY_TABLE:
			return "Alchemy Table"
		_:
			return "Crafting"


func resolve_result_item() -> ItemData:
	if result_item != null:
		return result_item
	if result_item_id != &"":
		return InventoryManager.get_item(result_item_id)
	return null
