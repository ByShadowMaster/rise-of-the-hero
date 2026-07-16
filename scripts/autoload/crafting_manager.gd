extends Node
## Central recipe registry and craft execution. Future recipes register via DataRegistry.

signal recipes_changed
signal craft_succeeded(recipe: CraftingRecipeData, result: ItemData, quantity: int)
signal craft_failed(recipe: CraftingRecipeData, reason: String)

var _recipes: Dictionary = {} ## id -> CraftingRecipeData


func register_recipe(recipe: CraftingRecipeData) -> void:
	if recipe == null or recipe.id == &"":
		return
	_recipes[recipe.id] = recipe
	recipes_changed.emit()


func get_recipe(recipe_id: StringName) -> CraftingRecipeData:
	return _recipes.get(recipe_id) as CraftingRecipeData


func get_all_recipes() -> Array[CraftingRecipeData]:
	var list: Array[CraftingRecipeData] = []
	for recipe in _recipes.values():
		if recipe is CraftingRecipeData:
			list.append(recipe as CraftingRecipeData)
	list.sort_custom(func(a: CraftingRecipeData, b: CraftingRecipeData) -> bool:
		return String(a.display_name) < String(b.display_name)
	)
	return list


func get_recipes_for_station(station: CraftingRecipeData.Station) -> Array[CraftingRecipeData]:
	var list: Array[CraftingRecipeData] = []
	for recipe in get_all_recipes():
		if recipe.station == station:
			list.append(recipe)
	return list


func get_owned_quantity(item_id: StringName) -> int:
	return InventoryManager.inventory.get_quantity(item_id)


func get_requirement_rows(recipe: CraftingRecipeData) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	if recipe == null:
		return rows
	for ingredient in recipe.ingredients:
		if ingredient == null or ingredient.item_id == &"":
			continue
		var need: int = maxi(1, ingredient.quantity)
		var have: int = get_owned_quantity(ingredient.item_id)
		var item: ItemData = InventoryManager.get_item(ingredient.item_id)
		rows.append({
			"item_id": ingredient.item_id,
			"item": item,
			"need": need,
			"have": have,
			"missing": maxi(0, need - have),
			"satisfied": have >= need,
			"display_name": item.display_name if item != null else String(ingredient.item_id),
		})
	return rows


func get_missing_materials(recipe: CraftingRecipeData) -> Array[Dictionary]:
	var missing: Array[Dictionary] = []
	for row in get_requirement_rows(recipe):
		if not bool(row.get("satisfied", false)):
			missing.append(row)
	return missing


func can_craft(recipe: CraftingRecipeData) -> bool:
	if recipe == null:
		return false
	if recipe.resolve_result_item() == null:
		return false
	if recipe.gold_cost > 0 and InventoryManager.gold < recipe.gold_cost:
		return false
	return get_missing_materials(recipe).is_empty()


func craft(recipe: CraftingRecipeData) -> bool:
	if recipe == null:
		craft_failed.emit(recipe, "Invalid recipe.")
		return false
	var result: ItemData = recipe.resolve_result_item()
	if result == null:
		craft_failed.emit(recipe, "Missing result item.")
		return false
	var missing := get_missing_materials(recipe)
	if not missing.is_empty():
		var names: PackedStringArray = PackedStringArray()
		for row in missing:
			names.append("%s x%d" % [row.get("display_name", "?"), int(row.get("missing", 1))])
		craft_failed.emit(recipe, "Missing: %s" % ", ".join(names))
		return false
	var gold_cost: int = maxi(0, recipe.gold_cost)
	if gold_cost > 0 and not InventoryManager.spend_gold(gold_cost):
		craft_failed.emit(recipe, "Need %dg." % gold_cost)
		return false
	for ingredient in recipe.ingredients:
		if ingredient == null:
			continue
		var removed: int = InventoryManager.remove_item(ingredient.item_id, maxi(1, ingredient.quantity))
		if removed < maxi(1, ingredient.quantity):
			if gold_cost > 0:
				InventoryManager.add_gold(gold_cost)
			craft_failed.emit(recipe, "Could not consume materials.")
			return false
	var qty: int = maxi(1, recipe.result_quantity)
	var to_add: ItemData = result
	if result is EquipmentData or result is WeaponData:
		to_add = result.duplicate(true) as ItemData
		if to_add is WeaponData:
			(to_add as WeaponData).sync_attack_bonus()
		if to_add is EquipmentData:
			(to_add as EquipmentData).ensure_instance_uid()
	var leftover: int = InventoryManager.add_item(to_add, qty)
	if leftover > 0:
		# Refund materials if inventory cannot accept crafted item.
		for ingredient in recipe.ingredients:
			if ingredient == null:
				continue
			var refund: ItemData = InventoryManager.get_item(ingredient.item_id)
			if refund != null:
				InventoryManager.add_item(refund, maxi(1, ingredient.quantity))
		if gold_cost > 0:
			InventoryManager.add_gold(gold_cost)
		craft_failed.emit(recipe, "Inventory full.")
		return false
	craft_succeeded.emit(recipe, to_add, qty)
	EventBus.notice.emit("Crafted [%s] %s x%d" % [
		ItemData.rarity_label(ItemData.get_rarity(to_add)),
		to_add.display_name,
		qty,
	])
	return true
