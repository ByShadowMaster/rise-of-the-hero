extends Node
## Tracks active/completed quests, progress from gameplay, and rewards.

signal quest_accepted(quest_id: StringName)
signal quest_progressed(quest_id: StringName)
signal quest_completed(quest_id: StringName)

const FOREST_BEAST_IDS: Array[StringName] = [&"slime", &"wolf"]

var quest_registry: Dictionary = {}
var active_quests: Dictionary = {}
var completed_quest_ids: Array[StringName] = []
var objective_progress: Dictionary = {}


func _ready() -> void:
	EventBus.enemy_died.connect(_on_enemy_died)
	EventBus.boss_defeated.connect(_on_boss_defeated)
	EventBus.area_entered.connect(_on_area_entered)
	EventBus.item_picked_up.connect(_on_item_picked_up)
	EventBus.dialogue_finished.connect(_on_dialogue_finished)
	InventoryManager.inventory_changed.connect(_on_inventory_changed)


func register_quest(quest: QuestData) -> void:
	if quest == null or quest.id == &"":
		return
	quest_registry[quest.id] = quest


func get_quest(quest_id: StringName) -> QuestData:
	return quest_registry.get(quest_id, null)


func get_quests_by_region(region: QuestData.QuestRegion) -> Array[QuestData]:
	var list: Array[QuestData] = []
	for quest in quest_registry.values():
		if quest is QuestData and (quest as QuestData).region == region:
			list.append(quest as QuestData)
	list.sort_custom(func(a: QuestData, b: QuestData) -> bool:
		return String(a.display_name) < String(b.display_name)
	)
	return list


func is_completed(quest_id: StringName) -> bool:
	return completed_quest_ids.has(quest_id)


func is_active(quest_id: StringName) -> bool:
	return active_quests.has(quest_id)


func get_quest_progress_ratio(quest_id: StringName) -> float:
	var quest: QuestData = get_quest(quest_id)
	if quest == null:
		quest = active_quests.get(quest_id) as QuestData
	if quest == null or quest.objectives.is_empty():
		return 1.0 if is_completed(quest_id) else 0.0
	if is_completed(quest_id):
		return 1.0
	var total_required := 0
	var total_progress := 0
	for objective in quest.objectives:
		if objective == null or objective.is_optional:
			continue
		total_required += maxi(1, objective.required_amount)
		var progress: int = 0
		if objective_progress.has(quest_id):
			progress = int(objective_progress[quest_id].get(objective.id, 0))
		total_progress += mini(progress, objective.required_amount)
	if total_required <= 0:
		return 0.0
	return clampf(float(total_progress) / float(total_required), 0.0, 1.0)


func get_active_quests_of_type(quest_type: QuestData.QuestType) -> Array[QuestData]:
	var list: Array[QuestData] = []
	for quest_id in active_quests.keys():
		var quest: QuestData = active_quests[quest_id]
		if quest != null and quest.quest_type == quest_type:
			list.append(quest)
	list.sort_custom(func(a: QuestData, b: QuestData) -> bool:
		if a.chapter != b.chapter:
			return a.chapter < b.chapter
		return String(a.display_name) < String(b.display_name)
	)
	return list


func get_completed_quests() -> Array[QuestData]:
	var list: Array[QuestData] = []
	for quest_id in completed_quest_ids:
		var quest: QuestData = get_quest(quest_id)
		if quest != null:
			list.append(quest)
	list.sort_custom(func(a: QuestData, b: QuestData) -> bool:
		return String(a.display_name) < String(b.display_name)
	)
	return list


func can_accept(quest_id: StringName) -> bool:
	var quest: QuestData = get_quest(quest_id)
	if quest == null or is_active(quest_id) or is_completed(quest_id):
		return false
	for required_id in quest.required_quests:
		if not is_completed(required_id):
			return false
	return true


func accept_quest(quest_id: StringName) -> bool:
	if not can_accept(quest_id):
		return false
	var quest: QuestData = get_quest(quest_id)
	active_quests[quest_id] = quest
	objective_progress[quest_id] = {}
	for objective in quest.objectives:
		if objective == null:
			continue
		objective_progress[quest_id][objective.id] = 0
	_sync_inventory_objectives(quest_id)
	if GameManager.current_area_id != &"":
		report_progress(QuestObjectiveData.ObjectiveType.EXPLORE, GameManager.current_area_id, 1)
	quest_accepted.emit(quest_id)
	EventBus.quest_accepted.emit(quest_id)
	EventBus.notice.emit("Quest accepted: %s" % quest.display_name)
	_try_complete(quest_id)
	return true


func can_turn_in(quest_id: StringName, npc_id: StringName = &"") -> bool:
	if not is_active(quest_id):
		return false
	var quest: QuestData = get_quest(quest_id)
	if quest == null:
		return false
	var has_deliver := false
	for objective in quest.objectives:
		if objective == null or objective.is_optional:
			continue
		if objective.objective_type == QuestObjectiveData.ObjectiveType.DELIVER:
			has_deliver = true
			if npc_id != &"" and objective.target_id != &"" and objective.target_id != npc_id:
				return false
			var item := objective.resolve_item_id()
			if item == &"":
				return false
			if not InventoryManager.has_item(item, maxi(1, objective.required_amount)):
				return false
		else:
			var current: int = int(objective_progress.get(quest_id, {}).get(objective.id, 0))
			if current < objective.required_amount:
				return false
	# Quests without DELIVER auto-complete; turn-in only needed when delivery remains.
	if not has_deliver:
		return false
	return true


func try_turn_in(quest_id: StringName, npc_id: StringName = &"") -> bool:
	if not can_turn_in(quest_id, npc_id):
		EventBus.notice.emit("You are not ready to turn this in.")
		return false
	var quest: QuestData = get_quest(quest_id)
	if quest == null:
		return false
	for objective in quest.objectives:
		if objective == null:
			continue
		if objective.objective_type != QuestObjectiveData.ObjectiveType.DELIVER:
			continue
		if npc_id != &"" and objective.target_id != &"" and objective.target_id != npc_id:
			continue
		var item := objective.resolve_item_id()
		var need := maxi(1, objective.required_amount)
		if InventoryManager.remove_item(item, need) < need:
			EventBus.notice.emit("Missing delivery items.")
			return false
		_set_objective_progress(quest_id, objective.id, need, objective.description)
	quest_progressed.emit(quest_id)
	EventBus.quest_updated.emit(quest_id)
	_try_complete(quest_id)
	return is_completed(quest_id)


func report_progress(
	objective_type: QuestObjectiveData.ObjectiveType,
	target_id: StringName,
	amount: int = 1
) -> void:
	if amount == 0 or active_quests.is_empty():
		return
	var quest_ids: Array = active_quests.keys()
	for quest_id in quest_ids:
		var quest: QuestData = active_quests.get(quest_id)
		if quest == null:
			continue
		var changed: bool = false
		for objective in quest.objectives:
			if objective == null:
				continue
			if objective.objective_type != objective_type:
				continue
			if not _objective_matches_target(objective, target_id):
				continue
			if not objective_progress.has(quest_id):
				objective_progress[quest_id] = {}
			var current: int = int(objective_progress[quest_id].get(objective.id, 0))
			if current >= objective.required_amount:
				continue
			var next_value: int = mini(objective.required_amount, current + amount)
			if next_value == current:
				continue
			objective_progress[quest_id][objective.id] = next_value
			changed = true
			EventBus.notice.emit(
				"%s (%d/%d)" % [objective.description, next_value, objective.required_amount]
			)
		if changed:
			quest_progressed.emit(quest_id)
			EventBus.quest_updated.emit(quest_id)
			_try_complete(quest_id)


func get_active_tracker_text() -> String:
	var info := get_active_tracker_info()
	if info.is_empty():
		return ""
	var title: String = String(info.get("title", ""))
	var objective: String = String(info.get("objective", ""))
	var current: int = int(info.get("current", 0))
	var required: int = int(info.get("required", 0))
	var region: String = String(info.get("region", ""))
	var prefix := "[%s] " % region if not region.is_empty() else ""
	if objective.is_empty():
		return "%s%s" % [prefix, title]
	return "%s%s\n• %s (%d/%d)" % [prefix, title, objective, current, required]


func get_active_tracker_info() -> Dictionary:
	if active_quests.is_empty():
		return {}
	var preferred := _preferred_active_quest_id()
	var quest: QuestData = active_quests.get(preferred)
	if quest == null:
		return {}
	var region := ""
	if quest.region != QuestData.QuestRegion.NONE:
		region = QuestData.region_label(quest.region)
	for objective in quest.objectives:
		if objective == null or objective.is_optional:
			continue
		var current: int = int(objective_progress.get(preferred, {}).get(objective.id, 0))
		if current < objective.required_amount:
			return {
				"quest_id": preferred,
				"title": quest.display_name,
				"objective": objective.description,
				"current": current,
				"required": objective.required_amount,
				"region": region,
			}
	return {
		"quest_id": preferred,
		"title": quest.display_name,
		"objective": "",
		"current": 0,
		"required": 0,
		"region": region,
	}


func _preferred_active_quest_id() -> StringName:
	for quest_id in active_quests.keys():
		var quest: QuestData = active_quests[quest_id]
		if quest != null and quest.quest_type == QuestData.QuestType.MAIN:
			return quest_id
	return active_quests.keys()[0]


func _objective_matches_target(objective: QuestObjectiveData, target_id: StringName) -> bool:
	if objective.objective_type == QuestObjectiveData.ObjectiveType.DELIVER:
		return objective.target_id == &"" or objective.target_id == target_id
	if objective.objective_type == QuestObjectiveData.ObjectiveType.COLLECT \
		or objective.objective_type == QuestObjectiveData.ObjectiveType.FIND:
		var item := objective.resolve_item_id()
		return item == &"" or item == target_id
	if objective.target_id == &"":
		if objective.objective_type == QuestObjectiveData.ObjectiveType.KILL:
			return FOREST_BEAST_IDS.has(target_id)
		return true
	return objective.target_id == target_id


func _on_enemy_died(_enemy: Node, enemy_id: StringName) -> void:
	if enemy_id == &"":
		return
	report_progress(QuestObjectiveData.ObjectiveType.KILL, enemy_id, 1)


func _on_boss_defeated(boss_id: StringName) -> void:
	if boss_id == &"":
		return
	report_progress(QuestObjectiveData.ObjectiveType.KILL, boss_id, 1)


func _on_area_entered(area_id: StringName) -> void:
	if area_id == &"":
		return
	report_progress(QuestObjectiveData.ObjectiveType.EXPLORE, area_id, 1)


func _on_item_picked_up(item: ItemData, quantity: int) -> void:
	if item == null or item.id == &"" or quantity <= 0:
		return
	report_progress(QuestObjectiveData.ObjectiveType.COLLECT, item.id, quantity)
	report_progress(QuestObjectiveData.ObjectiveType.FIND, item.id, quantity)
	_sync_inventory_objectives()


func _on_inventory_changed() -> void:
	_sync_inventory_objectives()


func _on_dialogue_finished(npc: Node) -> void:
	if npc == null or not (npc is NpcBase):
		return
	var npc_id: StringName = (npc as NpcBase).npc_id
	if npc_id == &"":
		return
	report_progress(QuestObjectiveData.ObjectiveType.TALK, npc_id, 1)


func _sync_inventory_objectives(only_quest_id: StringName = &"") -> void:
	var quest_ids: Array = active_quests.keys() if only_quest_id == &"" else [only_quest_id]
	for quest_id in quest_ids:
		var quest: QuestData = active_quests.get(quest_id)
		if quest == null:
			continue
		var changed := false
		for objective in quest.objectives:
			if objective == null:
				continue
			if (
				objective.objective_type != QuestObjectiveData.ObjectiveType.COLLECT
				and objective.objective_type != QuestObjectiveData.ObjectiveType.FIND
			):
				continue
			var item := objective.resolve_item_id()
			if item == &"":
				continue
			var have: int = InventoryManager.inventory.get_quantity(item)
			var next_value: int = mini(objective.required_amount, have)
			var current: int = int(objective_progress.get(quest_id, {}).get(objective.id, 0))
			if next_value == current:
				continue
			if not objective_progress.has(quest_id):
				objective_progress[quest_id] = {}
			objective_progress[quest_id][objective.id] = next_value
			changed = true
		if changed:
			quest_progressed.emit(quest_id)
			EventBus.quest_updated.emit(quest_id)
			_try_complete(quest_id)


func _set_objective_progress(
	quest_id: StringName,
	objective_id: StringName,
	value: int,
	description: String
) -> void:
	if not objective_progress.has(quest_id):
		objective_progress[quest_id] = {}
	objective_progress[quest_id][objective_id] = value
	EventBus.notice.emit("%s (%d)" % [description, value])


func _try_complete(quest_id: StringName) -> void:
	var quest: QuestData = active_quests.get(quest_id, null)
	if quest == null:
		return
	for objective in quest.objectives:
		if objective == null or objective.is_optional:
			continue
		# DELIVER waits for explicit turn-in.
		if objective.objective_type == QuestObjectiveData.ObjectiveType.DELIVER:
			var current_deliver: int = int(objective_progress[quest_id].get(objective.id, 0))
			if current_deliver < objective.required_amount:
				return
			continue
		var current: int = int(objective_progress[quest_id].get(objective.id, 0))
		if current < objective.required_amount:
			return
	_complete_quest(quest_id)


func _complete_quest(quest_id: StringName) -> void:
	var quest: QuestData = active_quests.get(quest_id, null)
	if quest == null:
		return
	active_quests.erase(quest_id)
	if not completed_quest_ids.has(quest_id):
		completed_quest_ids.append(quest_id)
	_grant_rewards(quest)
	if quest.unlocks_area != &"":
		GameManager.unlock_area(quest.unlocks_area)
	quest_completed.emit(quest_id)
	EventBus.quest_completed.emit(quest_id)
	EventBus.notice.emit("Quest complete: %s" % quest.display_name)


func _grant_rewards(quest: QuestData) -> void:
	if quest == null:
		return
	if quest.reward_gold > 0:
		InventoryManager.add_gold(quest.reward_gold)
	if quest.reward_experience > 0:
		var player := _get_player()
		if player != null and player.stats != null:
			player.stats.add_experience(quest.reward_experience)
	for item in quest.reward_items:
		if item == null:
			continue
		InventoryManager.register_item(item)
		var grant := item
		if item is EquipmentData or item is WeaponData:
			grant = item.duplicate(true) as ItemData
			if grant is WeaponData:
				(grant as WeaponData).sync_attack_bonus()
			if grant is EquipmentData:
				(grant as EquipmentData).ensure_instance_uid()
		InventoryManager.add_item(grant, 1)
	for i in quest.reward_item_ids.size():
		var item_id: StringName = quest.reward_item_ids[i]
		var qty: int = 1
		if i < quest.reward_item_quantities.size():
			qty = maxi(1, quest.reward_item_quantities[i])
		var resolved := _resolve_reward_item(item_id)
		if resolved == null:
			continue
		var grant := resolved
		if resolved is EquipmentData or resolved is WeaponData:
			grant = resolved.duplicate(true) as ItemData
			if grant is WeaponData:
				(grant as WeaponData).sync_attack_bonus()
			if grant is EquipmentData:
				(grant as EquipmentData).ensure_instance_uid()
		InventoryManager.add_item(grant, qty)
	for _i in quest.reward_equipment_count:
		var gear := EquipmentGenerator.generate(quest.reward_equipment_slot, quest.reward_equipment_rarity)
		if gear != null:
			InventoryManager.register_item(gear)
			InventoryManager.add_item(gear, 1)
	var parts: PackedStringArray = PackedStringArray()
	if quest.reward_gold > 0:
		parts.append("%dg" % quest.reward_gold)
	if quest.reward_experience > 0:
		parts.append("%d XP" % quest.reward_experience)
	for item in quest.reward_items:
		if item != null:
			parts.append(item.display_name)
	for i in quest.reward_item_ids.size():
		var resolved := InventoryManager.get_item(quest.reward_item_ids[i])
		var qty: int = 1
		if i < quest.reward_item_quantities.size():
			qty = maxi(1, quest.reward_item_quantities[i])
		if resolved != null:
			parts.append("%s x%d" % [resolved.display_name, qty])
	if quest.reward_equipment_count > 0:
		parts.append(
			"%s gear x%d" % [
				ItemData.rarity_label(quest.reward_equipment_rarity),
				quest.reward_equipment_count,
			]
		)
	if not parts.is_empty():
		EventBus.notice.emit("Rewards: %s" % ", ".join(parts))


func _resolve_reward_item(item_id: StringName) -> ItemData:
	var item: ItemData = InventoryManager.get_item(item_id)
	if item != null:
		return item
	var path := "res://data/items/%s.tres" % String(item_id)
	if ResourceLoader.exists(path):
		item = load(path) as ItemData
		if item != null:
			InventoryManager.register_item(item)
	return item


func _get_player() -> PlayerController:
	var tree := get_tree()
	if tree == null:
		return null
	for node in tree.get_nodes_in_group("player"):
		if node is PlayerController:
			return node as PlayerController
	return null


func write_to_save_data(data: SaveData) -> void:
	data.active_quest_ids.clear()
	for quest_id in active_quests.keys():
		data.active_quest_ids.append(quest_id)
	data.completed_quest_ids = completed_quest_ids.duplicate()
	data.quest_objective_progress = objective_progress.duplicate(true)


func apply_save_data(data: SaveData) -> void:
	active_quests.clear()
	completed_quest_ids = data.completed_quest_ids.duplicate()
	objective_progress = data.quest_objective_progress.duplicate(true)
	for quest_id in data.active_quest_ids:
		var quest: QuestData = get_quest(quest_id)
		if quest != null:
			active_quests[quest_id] = quest
			if not objective_progress.has(quest_id):
				objective_progress[quest_id] = {}
				for objective in quest.objectives:
					if objective != null:
						objective_progress[quest_id][objective.id] = 0


func reset_progress() -> void:
	active_quests.clear()
	completed_quest_ids.clear()
	objective_progress.clear()
