extends CanvasLayer
## Reusable crafting panel for forge and alchemy stations.

@onready var frame: PanelFrame = %PanelFrame
@onready var recipe_list: ItemList = %RecipeList
@onready var preview_label: Label = %PreviewLabel
@onready var requirements_box: VBoxContainer = %RequirementsBox
@onready var missing_label: Label = %MissingLabel
@onready var craft_button: Button = %CraftButton
@onready var upgrades_button: Button = %UpgradesButton
@onready var status_label: Label = %StatusLabel

var _station: CraftingRecipeData.Station = CraftingRecipeData.Station.BLACKSMITH_FORGE
var _recipes: Array[CraftingRecipeData] = []
var _selected_index: int = -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	frame.set_frame_visible(false)
	frame.close_requested.connect(close)
	UiStyle.apply_button(craft_button)
	UiStyle.apply_button(upgrades_button)
	preview_label.add_theme_color_override("font_color", UiStyle.body_color())
	missing_label.add_theme_color_override("font_color", Color(0.9, 0.35, 0.3))
	status_label.add_theme_color_override("font_color", UiStyle.muted_color())
	recipe_list.item_selected.connect(_on_recipe_selected)
	craft_button.pressed.connect(_on_craft_pressed)
	upgrades_button.pressed.connect(_on_upgrades_pressed)
	EventBus.crafting_requested.connect(open_station)
	CraftingManager.craft_succeeded.connect(_on_craft_succeeded)
	CraftingManager.craft_failed.connect(_on_craft_failed)
	InventoryManager.inventory_changed.connect(_on_inventory_changed)


func _unhandled_input(event: InputEvent) -> void:
	if not frame.visible:
		return
	if event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func open_station(station: int) -> void:
	_station = station as CraftingRecipeData.Station
	frame.set_title(CraftingRecipeData.station_label(_station))
	frame.set_frame_visible(true)
	frame.set_gold(InventoryManager.gold)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if GameManager.current_state == GameManager.GameState.PLAYING:
		GameManager.current_state = GameManager.GameState.DIALOGUE
	status_label.text = "Select a recipe to craft."
	upgrades_button.visible = _station == CraftingRecipeData.Station.BLACKSMITH_FORGE
	_refresh_recipes(true)


func close() -> void:
	frame.set_frame_visible(false)
	_selected_index = -1
	if GameManager.current_state == GameManager.GameState.DIALOGUE:
		GameManager.current_state = GameManager.GameState.PLAYING
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _refresh_recipes(keep_selection: bool = false) -> void:
	var previous_id := &""
	if keep_selection and _selected_index >= 0 and _selected_index < _recipes.size():
		previous_id = _recipes[_selected_index].id
	_recipes = CraftingManager.get_recipes_for_station(_station)
	recipe_list.clear()
	var select_to := -1
	for i in _recipes.size():
		var recipe := _recipes[i]
		var can := CraftingManager.can_craft(recipe)
		var mark := "" if can else "  !"
		recipe_list.add_item("%s%s" % [recipe.display_name, mark])
		if previous_id != &"" and recipe.id == previous_id:
			select_to = i
	if select_to >= 0:
		recipe_list.select(select_to)
		_selected_index = select_to
	elif not _recipes.is_empty():
		recipe_list.select(0)
		_selected_index = 0
	else:
		_selected_index = -1
	_refresh_details()


func _refresh_details() -> void:
	_clear_requirements()
	craft_button.disabled = true
	missing_label.text = ""
	frame.set_gold(InventoryManager.gold)
	if _selected_index < 0 or _selected_index >= _recipes.size():
		preview_label.text = "No recipes at this station."
		return
	var recipe := _recipes[_selected_index]
	var result := recipe.resolve_result_item()
	var rarity := ItemData.get_rarity(result) if result != null else ItemData.ItemRarity.COMMON
	var preview_lines: PackedStringArray = PackedStringArray()
	preview_lines.append(recipe.display_name)
	preview_lines.append(
		"%s · %s" % [
			ItemData.rarity_label(rarity),
			InventoryManager.get_item_type_label(result) if result != null else "Item",
		]
	)
	if result != null:
		preview_lines.append("Result: %s x%d" % [result.display_name, maxi(1, recipe.result_quantity)])
		if result is WeaponData:
			preview_lines.append("Damage: %d" % (result as WeaponData).get_weapon_damage())
		elif result is PotionData:
			preview_lines.append("Heals: %d HP" % (result as PotionData).effect_value)
	if recipe.gold_cost > 0:
		preview_lines.append("Gold cost: %dg" % recipe.gold_cost)
	if not recipe.description.is_empty():
		preview_lines.append(recipe.description)
	preview_label.text = "\n".join(preview_lines)
	preview_label.add_theme_color_override("font_color", ItemData.rarity_color(rarity))

	var missing_names: PackedStringArray = PackedStringArray()
	for row in CraftingManager.get_requirement_rows(recipe):
		var line := Label.new()
		var satisfied: bool = bool(row.get("satisfied", false))
		var have: int = int(row.get("have", 0))
		var need: int = int(row.get("need", 1))
		var name_text: String = str(row.get("display_name", "?"))
		line.text = "%s  %d / %d" % [name_text, have, need]
		line.add_theme_color_override(
			"font_color",
			UiStyle.body_color() if satisfied else Color(0.92, 0.35, 0.3)
		)
		requirements_box.add_child(line)
		if not satisfied:
			missing_names.append("%s x%d" % [name_text, int(row.get("missing", 1))])

	var gold_ok: bool = recipe.gold_cost <= 0 or InventoryManager.gold >= recipe.gold_cost
	if recipe.gold_cost > 0 and not gold_ok:
		missing_names.append("%dg" % recipe.gold_cost)

	if missing_names.is_empty() and gold_ok:
		missing_label.text = "Materials ready."
		missing_label.add_theme_color_override("font_color", Color(0.45, 0.8, 0.45))
		craft_button.disabled = false
	else:
		missing_label.text = "Missing: %s" % ", ".join(missing_names)
		missing_label.add_theme_color_override("font_color", Color(0.92, 0.35, 0.3))
		craft_button.disabled = true


func _clear_requirements() -> void:
	for child in requirements_box.get_children():
		child.queue_free()


func _on_recipe_selected(index: int) -> void:
	_selected_index = index
	_refresh_details()


func _on_craft_pressed() -> void:
	if _selected_index < 0 or _selected_index >= _recipes.size():
		return
	CraftingManager.craft(_recipes[_selected_index])


func _on_upgrades_pressed() -> void:
	close()
	EventBus.blacksmith_upgrade_requested.emit()


func _on_craft_succeeded(recipe: CraftingRecipeData, result: ItemData, quantity: int) -> void:
	status_label.text = "Crafted %s x%d." % [result.display_name, quantity]
	status_label.add_theme_color_override("font_color", ItemData.get_rarity_color(result))
	_refresh_recipes(true)


func _on_craft_failed(_recipe: CraftingRecipeData, reason: String) -> void:
	status_label.text = reason
	status_label.add_theme_color_override("font_color", Color(0.92, 0.35, 0.3))
	_refresh_details()


func _on_inventory_changed() -> void:
	if frame.visible:
		_refresh_recipes(true)
