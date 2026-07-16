extends CanvasLayer
## Chest loot panel with Take All.

const SLOT_SCENE: PackedScene = preload("res://ui/common/item_slot.tscn")

@onready var frame: PanelFrame = %PanelFrame
@onready var loot_row: HBoxContainer = %LootRow
@onready var take_all_button: Button = %TakeAllButton
@onready var status_label: Label = %StatusLabel

var _gold: int = 0
var _entries: Array = []
var _is_open: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	frame.set_frame_visible(false)
	frame.set_title("Chest")
	frame.close_requested.connect(_on_close_pressed)
	UiStyle.apply_button(take_all_button)
	status_label.add_theme_color_override("font_color", UiStyle.muted_color())
	take_all_button.pressed.connect(_on_take_all)
	EventBus.chest_opened.connect(_on_chest_opened)


func _unhandled_input(event: InputEvent) -> void:
	if not _is_open:
		return
	if event.is_action_pressed("ui_cancel"):
		_on_close_pressed()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_accept"):
		_on_take_all()
		get_viewport().set_input_as_handled()


func _on_chest_opened(_chest_id: StringName, items: Array, gold: int) -> void:
	_gold = gold
	_entries = items.duplicate(true)
	if SettingsManager != null and SettingsManager.auto_loot:
		_auto_loot_now()
		return
	_is_open = true
	frame.set_gold(InventoryManager.gold)
	frame.set_frame_visible(true)
	frame.panel.offset_left = -280.0
	frame.panel.offset_right = 280.0
	frame.panel.offset_top = -160.0
	frame.panel.offset_bottom = 160.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if GameManager.current_state == GameManager.GameState.PLAYING:
		GameManager.current_state = GameManager.GameState.DIALOGUE
	_rebuild_slots()
	if _gold <= 0 and _entries.is_empty():
		status_label.text = "The chest is empty."
	else:
		status_label.text = "Take loot or close to drop leftovers."


func _auto_loot_now() -> void:
	if _gold > 0:
		InventoryManager.add_gold(_gold)
		EventBus.notice.emit("Took %dg" % _gold)
		_gold = 0
	var remaining: Array = []
	for entry in _entries:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var item: ItemData = entry.get("item") as ItemData
		var quantity: int = int(entry.get("quantity", 1))
		if item == null or quantity <= 0:
			continue
		var leftover: int = InventoryManager.add_item(item, quantity)
		var taken: int = quantity - leftover
		if taken > 0:
			_emit_loot_notice(item, taken)
		if leftover > 0:
			entry["quantity"] = leftover
			remaining.append(entry)
	_entries = remaining
	if not remaining.is_empty() or _gold > 0:
		# Fall back to normal UI if inventory could not take everything.
		_is_open = true
		frame.set_gold(InventoryManager.gold)
		frame.set_frame_visible(true)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if GameManager.current_state == GameManager.GameState.PLAYING:
			GameManager.current_state = GameManager.GameState.DIALOGUE
		_rebuild_slots()
		status_label.text = "Inventory full — leftover remains."
		return
	_gold = 0
	_entries.clear()


func _rebuild_slots() -> void:
	for child in loot_row.get_children():
		child.queue_free()
	if _gold > 0:
		var gold_slot := SLOT_SCENE.instantiate() as ItemSlotView
		loot_row.add_child(gold_slot)
		gold_slot.clear_slot()
		gold_slot.icon_label.text = "G"
		gold_slot.qty_label.text = str(_gold)
		gold_slot.button.tooltip_text = "%d Gold" % _gold
		gold_slot.slot_pressed.connect(func(_s: ItemSlotView) -> void: _take_gold())
	for entry in _entries:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var item: ItemData = entry.get("item") as ItemData
		var quantity: int = int(entry.get("quantity", 1))
		if item == null or quantity <= 0:
			continue
		var slot := SLOT_SCENE.instantiate() as ItemSlotView
		loot_row.add_child(slot)
		slot.setup(item, quantity)
		_apply_loot_rarity_cue(slot, entry, item)
		var captured_item := item
		slot.slot_pressed.connect(func(_s: ItemSlotView) -> void: _take_item(captured_item))
	if _gold <= 0 and _entries.is_empty():
		status_label.text = "Empty."


func _apply_loot_rarity_cue(slot: ItemSlotView, entry: Dictionary, item: ItemData) -> void:
	var rarity := ItemData.get_rarity(item)
	var color := ItemData.rarity_color(rarity)
	slot.modulate = Color.WHITE
	if bool(entry.get("boss_exclusive", false)):
		slot.button.tooltip_text = "Boss Exclusive · %s" % slot.button.tooltip_text
	elif bool(entry.get("is_rare", false)) or rarity >= ItemData.ItemRarity.RARE:
		slot.button.tooltip_text = "Rare Drop · %s" % slot.button.tooltip_text
	if slot.icon_label != null:
		slot.icon_label.add_theme_color_override("font_color", color)


func _take_gold() -> void:
	if _gold <= 0:
		return
	InventoryManager.add_gold(_gold)
	EventBus.notice.emit("Took %dg" % _gold)
	_gold = 0
	frame.set_gold(InventoryManager.gold)
	_rebuild_slots()
	_close_if_empty()


func _take_item(item: ItemData) -> void:
	if item == null:
		return
	for i in range(_entries.size() - 1, -1, -1):
		var entry = _entries[i]
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var entry_item: ItemData = entry.get("item") as ItemData
		if entry_item == null or entry_item.id != item.id:
			continue
		var quantity: int = int(entry.get("quantity", 1))
		var leftover: int = InventoryManager.add_item(entry_item, quantity)
		var taken: int = quantity - leftover
		if taken <= 0:
			status_label.text = "No inventory space."
			return
		_emit_loot_notice(entry_item, taken)
		if leftover > 0:
			entry["quantity"] = leftover
			status_label.text = "Inventory almost full."
		else:
			_entries.remove_at(i)
		_rebuild_slots()
		_close_if_empty()
		return


func _emit_loot_notice(item: ItemData, quantity: int) -> void:
	var rarity := ItemData.get_rarity(item)
	var prefix := ItemData.rarity_label(rarity)
	EventBus.notice.emit("Took [%s] %s x%d" % [prefix, item.display_name, quantity])


func _on_take_all() -> void:
	if _gold > 0:
		InventoryManager.add_gold(_gold)
		EventBus.notice.emit("Took %dg" % _gold)
		_gold = 0
	var remaining: Array = []
	for entry in _entries:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var item: ItemData = entry.get("item") as ItemData
		var quantity: int = int(entry.get("quantity", 1))
		if item == null or quantity <= 0:
			continue
		var leftover: int = InventoryManager.add_item(item, quantity)
		var taken: int = quantity - leftover
		if taken > 0:
			_emit_loot_notice(item, taken)
		if leftover > 0:
			entry["quantity"] = leftover
			remaining.append(entry)
			status_label.text = "Inventory full — leftover remains."
	_entries = remaining
	frame.set_gold(InventoryManager.gold)
	_rebuild_slots()
	_close_if_empty()


func _close_if_empty() -> void:
	if _gold <= 0 and _entries.is_empty():
		close()


func _on_close_pressed() -> void:
	_drop_leftovers()
	close()


func close() -> void:
	_is_open = false
	frame.set_frame_visible(false)
	_gold = 0
	_entries.clear()
	if GameManager.current_state == GameManager.GameState.DIALOGUE:
		GameManager.current_state = GameManager.GameState.PLAYING
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _drop_leftovers() -> void:
	var parent: Node = get_tree().current_scene
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if parent == null or player == null:
		return
	if _gold <= 0 and _entries.is_empty():
		return
	var origin: Vector3 = player.global_position + Vector3(0, 0.4, 0.6)
	if _gold > 0:
		InventoryManager.spawn_world_pickup(parent, origin, null, 0, _gold)
	var i: int = 1
	for entry in _entries:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var item: ItemData = entry.get("item") as ItemData
		var quantity: int = int(entry.get("quantity", 1))
		if item == null or quantity <= 0:
			continue
		var offset := Vector3(sin(float(i)) * 0.4, 0.0, cos(float(i)) * 0.4)
		InventoryManager.spawn_world_pickup(parent, origin + offset, item, quantity, 0)
		i += 1
