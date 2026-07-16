class_name HotbarView
extends PanelContainer
## Compact 8-slot action hotbar with HUD chrome.

signal slot_activated(index: int)

const SLOT_SCENE: PackedScene = preload("res://ui/common/item_slot.tscn")
const SLOT_COUNT: int = 8

@onready var slots_row: HBoxContainer = %SlotsRow

var _slots: Array[ItemSlotView] = []
var _slot_size: float = 46.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", UiStyle.hud_panel_style())
	if slots_row:
		slots_row.alignment = BoxContainer.ALIGNMENT_CENTER
		slots_row.add_theme_constant_override("separation", 6)
		slots_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_slots()
	InventoryManager.inventory_changed.connect(refresh)
	InventoryManager.hotbar_changed.connect(refresh)
	refresh()


func set_hud_scale(scale_factor: float) -> void:
	_slot_size = clampf(round(46.0 * scale_factor), 40.0, 58.0)
	for slot in _slots:
		var size := Vector2(_slot_size, _slot_size)
		slot.slot_size = size
		slot.custom_minimum_size = size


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
	if slots_row == null:
		return
	for child in slots_row.get_children():
		child.queue_free()
	_slots.clear()
	for i in SLOT_COUNT:
		var slot := SLOT_SCENE.instantiate() as ItemSlotView
		var size := Vector2(_slot_size, _slot_size)
		slot.slot_size = size
		slot.custom_minimum_size = size
		slot.hotbar_index = i
		slot.slot_kind = &"hotbar"
		slot.enable_drag = false
		slot.show_comparison_tooltip = false
		slot.slot_pressed.connect(_on_slot_pressed)
		slots_row.add_child(slot)
		_slots.append(slot)


func _on_slot_pressed(slot: ItemSlotView) -> void:
	if slot.hotbar_index >= 0:
		activate_slot(slot.hotbar_index)
