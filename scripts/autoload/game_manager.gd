extends Node
## Owns high-level game flow: menus, pause, and area transitions.

enum GameState {
	MAIN_MENU,
	PLAYING,
	PAUSED,
	DIALOGUE,
	CUTSCENE,
	GAME_OVER,
}

const MAIN_MENU_SCENE: String = "res://ui/menus/main_menu.tscn"
const GAME_SCENE: String = "res://scenes/levels/open_world/open_world.tscn"
const KEY_FRAGMENTS_REQUIRED: int = 4
const GUARDIAN_BOSS_IDS: Array[StringName] = [
	&"forest_guardian",
	&"spider_queen",
	&"ancient_knight",
	&"demon_general",
]

var current_state: GameState = GameState.MAIN_MENU
var current_area_id: StringName = &"village"
var unlocked_areas: Array[StringName] = [&"village"]
var collected_key_fragments: int = 0
var defeated_boss_ids: Array[StringName] = []
var opened_chest_ids: Array[StringName] = []
var story_ending_seen: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	EventBus.boss_defeated.connect(_on_story_boss_defeated)
	EventBus.quest_completed.connect(_on_story_quest_completed)


func start_new_game() -> void:
	current_state = GameState.PLAYING
	current_area_id = &"village"
	unlocked_areas = [&"village"]
	collected_key_fragments = 0
	defeated_boss_ids.clear()
	opened_chest_ids.clear()
	story_ending_seen = false
	QuestManager.reset_progress()
	LoreManager.reset()
	WorldEventManager.clear_active_events()
	WorldEventManager.set_enabled(true)
	_give_starter_kit()
	LoadingManager.load_game_world(&"village")


func _give_starter_kit() -> void:
	InventoryManager.inventory.clear()
	InventoryManager._clear_equipment()
	InventoryManager.gold = 0
	InventoryManager.hotbar_item_ids.clear()
	InventoryManager._ensure_hotbar()
	InventoryManager.add_gold(75)
	var rusty: ItemData = InventoryManager.get_item(&"rusty_sword")
	if rusty == null:
		rusty = load("res://data/items/rusty_sword.tres") as ItemData
		if rusty != null:
			InventoryManager.register_item(rusty)
	if rusty is WeaponData:
		var weapon := (rusty as WeaponData).duplicate(true) as WeaponData
		weapon.sync_attack_bonus()
		weapon.rarity = ItemData.ItemRarity.COMMON
		InventoryManager.equip_weapon(weapon)
	# Starter armor rolls (common) so the full equipment loop is playable immediately.
	for slot in [
		EquipmentData.EquipmentSlot.HELMET,
		EquipmentData.EquipmentSlot.CHEST,
		EquipmentData.EquipmentSlot.GLOVES,
		EquipmentData.EquipmentSlot.BOOTS,
		EquipmentData.EquipmentSlot.SHIELD,
	]:
		InventoryManager.add_item(EquipmentGenerator.generate(slot, ItemData.ItemRarity.COMMON), 1)
	var potion: ItemData = InventoryManager.get_item(&"health_potion")
	if potion == null:
		potion = load("res://data/items/health_potion.tres") as ItemData
		if potion != null:
			InventoryManager.register_item(potion)
	if potion != null:
		InventoryManager.add_item(potion, 2)
		InventoryManager.assign_item_to_hotbar(potion, 0)
	# Starter crafting materials so forge/alchemy are usable immediately.
	_add_starter_material(&"wood", 4)
	_add_starter_material(&"stone", 3)
	_add_starter_material(&"iron_ore", 2)
	_add_starter_material(&"slime_gel", 2)


func _add_starter_material(item_id: StringName, quantity: int) -> void:
	var item: ItemData = InventoryManager.get_item(item_id)
	if item == null:
		item = load("res://data/items/%s.tres" % String(item_id)) as ItemData
		if item != null:
			InventoryManager.register_item(item)
	if item != null:
		InventoryManager.add_item(item, quantity)


func return_to_main_menu() -> void:
	current_state = GameState.MAIN_MENU
	WorldEventManager.set_enabled(false)
	WorldEventManager.clear_active_events()
	get_tree().paused = false
	LoadingManager.load_main_menu()


## Death penalty: keep inventory, lose 15% gold, revive at 50% HP in village.
const DEATH_GOLD_PENALTY_RATIO: float = 0.15


func preview_death_gold_loss() -> int:
	return int(floor(float(InventoryManager.gold) * DEATH_GOLD_PENALTY_RATIO))


## Death penalty: keep inventory, lose gold, revive at 50% HP in village.
func respawn_in_village() -> void:
	if current_state != GameState.GAME_OVER:
		return
	var player := _get_player()
	if player == null:
		return
	var gold_lost: int = preview_death_gold_loss()
	if gold_lost > 0:
		InventoryManager.spend_gold(gold_lost)
	var spawn_position := _find_village_spawn_position()
	player.respawn_at(spawn_position, 0.5)
	current_area_id = &"village"
	current_state = GameState.PLAYING
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	EventBus.area_entered.emit(&"village")
	EventBus.player_respawned.emit(player, gold_lost)
	if gold_lost > 0:
		EventBus.notice.emit("Lost %dg. Respawned in the village." % gold_lost)
	else:
		EventBus.notice.emit("Respawned in the village.")


func _find_village_spawn_position() -> Vector3:
	var tree := get_tree()
	if tree != null:
		for node in tree.get_nodes_in_group("player_spawn"):
			if node is SpawnPoint:
				var spawn := node as SpawnPoint
				if spawn.is_player_spawn:
					return spawn.global_position
			elif node is Node3D:
				return (node as Node3D).global_position
		var marker := tree.get_first_node_in_group("village_spawn")
		if marker is Node3D:
			return (marker as Node3D).global_position
		var world := tree.current_scene
		if world != null:
			var spawn_node := world.get_node_or_null("World/PlayerSpawn")
			if spawn_node is Node3D:
				return (spawn_node as Node3D).global_position
	return Vector3(0.0, 2.4, 55.0)


func _get_player() -> PlayerController:
	var tree := get_tree()
	if tree == null:
		return null
	for node in tree.get_nodes_in_group("player"):
		if node is PlayerController:
			return node as PlayerController
	return null


func pause_game() -> void:
	if current_state != GameState.PLAYING:
		return
	current_state = GameState.PAUSED
	get_tree().paused = true
	EventBus.game_paused.emit()


func resume_game() -> void:
	if current_state != GameState.PAUSED:
		return
	current_state = GameState.PLAYING
	get_tree().paused = false
	EventBus.game_resumed.emit()


func toggle_pause() -> void:
	if current_state == GameState.PAUSED:
		resume_game()
	elif current_state == GameState.PLAYING:
		pause_game()


func change_area(area_id: StringName, scene_path: String) -> void:
	if not is_area_unlocked(area_id):
		return
	current_area_id = area_id
	EventBus.area_entered.emit(area_id)
	LoadingManager.load_scene(scene_path, area_id)


func unlock_area(area_id: StringName) -> void:
	if unlocked_areas.has(area_id):
		return
	unlocked_areas.append(area_id)
	EventBus.area_unlocked.emit(area_id)


func is_area_unlocked(area_id: StringName) -> bool:
	return unlocked_areas.has(area_id)


func register_boss_defeated(boss_id: StringName) -> void:
	if defeated_boss_ids.has(boss_id):
		return
	defeated_boss_ids.append(boss_id)
	if GUARDIAN_BOSS_IDS.has(boss_id):
		collected_key_fragments = mini(KEY_FRAGMENTS_REQUIRED, collected_key_fragments + 1)
		EventBus.notice.emit(
			"Key Fragments: %d / %d" % [collected_key_fragments, KEY_FRAGMENTS_REQUIRED]
		)
		if collected_key_fragments >= KEY_FRAGMENTS_REQUIRED:
			unlock_demon_castle()
	EventBus.boss_defeated.emit(boss_id)


func unlock_demon_castle() -> void:
	if is_area_unlocked(&"demon_castle"):
		return
	unlock_area(&"demon_castle")
	EventBus.notice.emit("◆ The four seals sing as one — the Demon Castle unlocks!")


func can_enter_demon_castle() -> bool:
	return collected_key_fragments >= KEY_FRAGMENTS_REQUIRED or is_area_unlocked(&"demon_castle")


func _on_story_boss_defeated(boss_id: StringName) -> void:
	if boss_id == &"demon_king":
		_try_trigger_ending()


func _on_story_quest_completed(quest_id: StringName) -> void:
	if quest_id == &"main_ch5_rise_of_the_hero":
		_try_trigger_ending()


func _try_trigger_ending() -> void:
	if story_ending_seen:
		return
	var king_down := defeated_boss_ids.has(&"demon_king")
	var ch5_done := QuestManager.is_completed(&"main_ch5_rise_of_the_hero")
	if not king_down and not ch5_done:
		return
	story_ending_seen = true
	# Let kill rewards/notices settle before the finale card.
	get_tree().create_timer(1.4).timeout.connect(func() -> void:
		EventBus.story_ending_requested.emit()
	)


func apply_save_data(data: SaveData) -> void:
	current_area_id = data.current_area_id
	unlocked_areas = data.unlocked_areas.duplicate()
	collected_key_fragments = data.collected_key_fragments
	defeated_boss_ids = data.defeated_boss_ids.duplicate()
	opened_chest_ids = data.opened_chest_ids.duplicate()


func write_to_save_data(data: SaveData) -> void:
	data.current_area_id = current_area_id
	data.unlocked_areas = unlocked_areas.duplicate()
	data.collected_key_fragments = collected_key_fragments
	data.defeated_boss_ids = defeated_boss_ids.duplicate()
	data.opened_chest_ids = opened_chest_ids.duplicate()
