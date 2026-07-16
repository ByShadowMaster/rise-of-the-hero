class_name Chest
extends Node3D
## Interactable loot chest with open animation and generated rewards.

signal opened(chest_id: StringName, items: Array, gold: int)

@export var chest_id: StringName = &""
@export var loot_table: LootTableData
@export var is_opened: bool = false
@export var open_duration: float = 0.35
@export var lid_open_degrees: float = -110.0
@export var grant_gold_directly: bool = false
@export var use_loot_ui: bool = true

@onready var interactable: InteractableComponent = $InteractableComponent
@onready var loot_drop: LootDropComponent = $LootDropComponent
@onready var lid_pivot: Node3D = get_node_or_null("LidPivot")

var _is_animating: bool = false


func _ready() -> void:
	add_to_group("chest")
	if interactable != null:
		interactable.prompt_text = "Open Chest"
		interactable.interacted.connect(_on_interacted)
	if loot_drop != null and loot_table != null:
		loot_drop.loot_table = loot_table
	if chest_id != &"" and _was_already_opened():
		_apply_opened_visual(false)
		is_opened = true
		if interactable != null:
			interactable.set_enabled(false)


func _on_interacted(_actor: Node) -> void:
	if is_opened or _is_animating:
		return
	if GameManager.current_state != GameManager.GameState.PLAYING:
		return
	open_chest()


func open_chest() -> void:
	if is_opened or _is_animating:
		return
	is_opened = true
	_is_animating = true
	if interactable != null:
		interactable.set_enabled(false)
	AudioManager.play_sfx_id(&"chest_open")
	_play_open_animation()


func _play_open_animation() -> void:
	if lid_pivot == null:
		_finish_open()
		return
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_BACK)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(lid_pivot, "rotation_degrees:x", lid_open_degrees, open_duration)
	tween.tween_callback(_finish_open)


func _finish_open() -> void:
	_is_animating = false
	var result: Dictionary = _generate_loot()
	var items: Array = result.get("items", [])
	var gold: int = int(result.get("gold", 0))
	_register_opened()
	if VfxManager != null:
		VfxManager.play(&"chest_open", global_position + Vector3(0, 0.55, 0))
	opened.emit(chest_id, items, gold)
	EventBus.chest_opened.emit(chest_id, items, gold)
	if use_loot_ui:
		_announce_loot(items, gold)
	else:
		_spawn_rewards(items, gold)
		_announce_loot(items, gold)


func _generate_loot() -> Dictionary:
	if loot_table != null:
		return loot_table.roll({"is_boss": false, "luck": 0.05})
	return {"items": [], "gold": randi_range(5, 15)}


func _spawn_rewards(items: Array, gold: int) -> void:
	var parent: Node = get_tree().current_scene
	if parent == null:
		parent = get_parent()
	if parent == null:
		return
	var drop_origin: Vector3 = global_position + Vector3(0.0, 0.55, 0.55)
	if grant_gold_directly and gold > 0:
		InventoryManager.add_gold(gold)
		gold = 0
	_spawn_with_offsets(parent, drop_origin, items, gold)


func _spawn_with_offsets(parent: Node, origin: Vector3, items: Array, gold: int) -> void:
	var index: int = 0
	if gold > 0:
		InventoryManager.spawn_world_pickup(parent, origin + _offset_for(index), null, 0, gold)
		index += 1
	for entry in items:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var item: ItemData = entry.get("item") as ItemData
		var quantity: int = int(entry.get("quantity", 1))
		if item == null or quantity <= 0:
			continue
		InventoryManager.spawn_world_pickup(parent, origin + _offset_for(index), item, quantity, 0)
		index += 1


func _offset_for(index: int) -> Vector3:
	var angle: float = float(index) * 1.1
	return Vector3(sin(angle) * 0.55, 0.0, cos(angle) * 0.55)


func _announce_loot(items: Array, gold: int) -> void:
	var parts: PackedStringArray = PackedStringArray()
	if gold > 0:
		parts.append("%dg" % gold)
	for entry in items:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var item: ItemData = entry.get("item") as ItemData
		var quantity: int = int(entry.get("quantity", 1))
		if item == null:
			continue
		parts.append(_loot_part_label(item, quantity))
	if parts.is_empty():
		EventBus.notice.emit("The chest is empty...")
	else:
		EventBus.notice.emit("Chest opened: %s" % ", ".join(parts))


func _loot_part_label(item: ItemData, quantity: int) -> String:
	if item == null:
		return "item"
	var rarity := ItemData.get_rarity(item)
	return "[%s] %s x%d" % [ItemData.rarity_label(rarity), item.display_name, quantity]


func _register_opened() -> void:
	if chest_id == &"":
		return
	if not GameManager.opened_chest_ids.has(chest_id):
		GameManager.opened_chest_ids.append(chest_id)


func _was_already_opened() -> bool:
	return chest_id != &"" and GameManager.opened_chest_ids.has(chest_id)


func _apply_opened_visual(animate: bool) -> void:
	if lid_pivot == null:
		return
	if animate:
		var tween := create_tween()
		tween.set_trans(Tween.TRANS_BACK)
		tween.set_ease(Tween.EASE_OUT)
		tween.tween_property(lid_pivot, "rotation_degrees:x", lid_open_degrees, open_duration)
	else:
		lid_pivot.rotation_degrees.x = lid_open_degrees
