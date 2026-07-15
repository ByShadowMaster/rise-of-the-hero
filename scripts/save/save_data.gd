class_name SaveData
extends Resource
## Serializable snapshot of all persistent game state.

@export var version: int = 1
@export var player_position: Vector3 = Vector3.ZERO
@export var player_rotation_y: float = 0.0
@export var current_area_id: StringName = &"village"
@export var health: int = 100
@export var max_health: int = 100
@export var attack: int = 5
@export var defense: int = 0
@export var move_speed: float = 5.0
@export var level: int = 1
@export var experience: int = 0
@export var gold: int = 0
@export var equipped_weapon_id: StringName = &""
@export var equipped_items: Array[Dictionary] = []
@export var inventory_slots: Array[Dictionary] = []
@export var hotbar_item_ids: Array[StringName] = []
@export var active_quest_ids: Array[StringName] = []
@export var completed_quest_ids: Array[StringName] = []
@export var quest_objective_progress: Dictionary = {}
@export var unlocked_areas: Array[StringName] = [&"village"]
@export var collected_key_fragments: int = 0
@export var defeated_boss_ids: Array[StringName] = []
@export var opened_chest_ids: Array[StringName] = []
@export var unlocked_lore_ids: Array[StringName] = []
@export var playtime_seconds: float = 0.0
@export var saved_at_unix: int = 0


func to_dictionary() -> Dictionary:
	return {
		"version": version,
		"saved_at_unix": saved_at_unix,
		"player_position": {
			"x": player_position.x,
			"y": player_position.y,
			"z": player_position.z,
		},
		"player_rotation_y": player_rotation_y,
		"current_area_id": String(current_area_id),
		"health": health,
		"max_health": max_health,
		"attack": attack,
		"defense": defense,
		"move_speed": move_speed,
		"level": level,
		"experience": experience,
		"gold": gold,
		"equipped_weapon_id": String(equipped_weapon_id),
		"equipped_items": equipped_items.duplicate(true),
		"inventory_slots": inventory_slots.duplicate(true),
		"hotbar_item_ids": _string_names_to_array(hotbar_item_ids),
		"active_quest_ids": _string_names_to_array(active_quest_ids),
		"completed_quest_ids": _string_names_to_array(completed_quest_ids),
		"quest_objective_progress": quest_objective_progress.duplicate(true),
		"unlocked_areas": _string_names_to_array(unlocked_areas),
		"collected_key_fragments": collected_key_fragments,
		"defeated_boss_ids": _string_names_to_array(defeated_boss_ids),
		"opened_chest_ids": _string_names_to_array(opened_chest_ids),
		"unlocked_lore_ids": _string_names_to_array(unlocked_lore_ids),
		"playtime_seconds": playtime_seconds,
	}


func from_dictionary(data: Dictionary) -> void:
	version = int(data.get("version", 1))
	saved_at_unix = int(data.get("saved_at_unix", 0))
	var pos: Dictionary = data.get("player_position", {})
	player_position = Vector3(
		float(pos.get("x", 0.0)),
		float(pos.get("y", 0.0)),
		float(pos.get("z", 0.0)),
	)
	player_rotation_y = float(data.get("player_rotation_y", 0.0))
	current_area_id = StringName(str(data.get("current_area_id", "village")))
	health = int(data.get("health", 100))
	max_health = int(data.get("max_health", 100))
	attack = int(data.get("attack", 5))
	defense = int(data.get("defense", 0))
	move_speed = float(data.get("move_speed", 5.0))
	level = int(data.get("level", 1))
	experience = int(data.get("experience", 0))
	gold = int(data.get("gold", 0))
	equipped_weapon_id = StringName(str(data.get("equipped_weapon_id", "")))
	equipped_items.clear()
	for entry in data.get("equipped_items", []):
		if typeof(entry) == TYPE_DICTIONARY:
			equipped_items.append(entry)
	inventory_slots.clear()
	for slot in data.get("inventory_slots", []):
		if typeof(slot) == TYPE_DICTIONARY:
			inventory_slots.append(slot)
	hotbar_item_ids = _array_to_string_names(data.get("hotbar_item_ids", []))
	active_quest_ids = _array_to_string_names(data.get("active_quest_ids", []))
	completed_quest_ids = _array_to_string_names(data.get("completed_quest_ids", []))
	quest_objective_progress = data.get("quest_objective_progress", {})
	unlocked_areas = _array_to_string_names(data.get("unlocked_areas", ["village"]))
	collected_key_fragments = int(data.get("collected_key_fragments", 0))
	defeated_boss_ids = _array_to_string_names(data.get("defeated_boss_ids", []))
	opened_chest_ids = _array_to_string_names(data.get("opened_chest_ids", []))
	unlocked_lore_ids = _array_to_string_names(data.get("unlocked_lore_ids", []))
	playtime_seconds = float(data.get("playtime_seconds", 0.0))


func _string_names_to_array(values: Array[StringName]) -> Array:
	var result: Array = []
	for value in values:
		result.append(String(value))
	return result


func _array_to_string_names(values: Array) -> Array[StringName]:
	var result: Array[StringName] = []
	for value in values:
		result.append(StringName(str(value)))
	return result
