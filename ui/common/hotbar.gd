class_name HotbarView
extends HBoxContainer
## 8-slot action hotbar.

signal slot_activated(index: int)

const SLOT_SCENE: PackedScene = preload("res://ui/common/item_slot.tscn")
const SLOT_COUNT: int = 8

var _slots: Array[ItemSlotView] = []


func _ready() -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 8)
	_build_slots()
	InventoryManager.inventory_changed.connect(refresh)
	InventoryManager.hotbar_changed.connect(refresh)
	refresh()


func _unhandled_input(event: InputEvent) -> void:
	if GameManager.current_state != GameManager.GameState.PLAYING:
		return
	for i in SLOT_COUNT:
		var action := "hotbar_%d" % (i + 1)
		if event.is_action_pressed(action):
			activate_slot(i)
			get_viewport().set_input_as_handled()
			return


func activate_slot(index: int) -> void:
	if InventoryManager.use_hotbar_slot(index):
		slot_activated.emit(index)
		refresh()


func refresh() -> void:
	for i in _slots.size():
		var slot := _slots[i]
		var item_id: StringName = InventoryManager.get_hotbar_item_id(i)
		var item: ItemData = InventoryManager.get_item(item_id)
		var qty: int = 0
		if item != null:
			qty = InventoryManager.inventory.get_quantity(item_id)
		if item == null or qty <= 0:
			slot.clear_slot()
		else:
			slot.setup(item, qty)
		slot.set_key_text(str(i + 1))
		slot.show_key_label = true


func _build_slots() -> void:
	for child in get_children():
		child.queue_free()
	_slots.clear()
	for i in SLOT_COUNT:
		var slot := SLOT_SCENE.instantiate() as ItemSlotView
		slot.slot_size = Vector2(48, 48)
		slot.custom_minimum_size = Vector2(48, 48)
		slot.hotbar_index = i
		slot.slot_pressed.connect(_on_slot_pressed)
		add_child(slot)
		_slots.append(slot)


func _on_slot_pressed(slot: ItemSlotView) -> void:
	if slot.hotbar_index >= 0:
		activate_slot(slot.hotbar_index)
