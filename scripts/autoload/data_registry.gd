extends Node
## Loads and registers starting data definitions at boot.

const ITEM_DIR: String = "res://data/items/"
const ENEMY_DIR: String = "res://data/enemies/"
const QUEST_DIR: String = "res://data/quests/"
const SHOP_DIR: String = "res://data/shops/"
const RECIPE_DIR: String = "res://data/recipes/"


func _ready() -> void:
	_register_resources(ITEM_DIR, _register_item)
	_register_resources(QUEST_DIR, _register_quest)
	MainStoryCatalog.register_all()
	SideQuestCatalog.register_all()
	LoreCatalog.register_all()
	_register_resources(SHOP_DIR, func(_res: Resource) -> void: pass)
	_register_resources(RECIPE_DIR, _register_recipe)


func _register_resources(directory: String, handler: Callable) -> void:
	var dir := DirAccess.open(directory)
	if dir == null:
		return
	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while file_name != "":
		if not dir.current_is_dir() and file_name.ends_with(".tres"):
			var resource: Resource = load(directory.path_join(file_name))
			if resource != null:
				handler.call(resource)
		file_name = dir.get_next()
	dir.list_dir_end()


func _register_item(resource: Resource) -> void:
	if resource is ItemData:
		InventoryManager.register_item(resource as ItemData)


func _register_quest(resource: Resource) -> void:
	if resource is QuestData:
		QuestManager.register_quest(resource as QuestData)


func _register_recipe(resource: Resource) -> void:
	if resource is CraftingRecipeData:
		CraftingManager.register_recipe(resource as CraftingRecipeData)
