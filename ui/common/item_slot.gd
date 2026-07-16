class_name ItemSlotView
extends PanelContainer
## Reusable inventory / hotbar / chest item slot with drag-drop and rich tooltips.

signal slot_pressed(slot: ItemSlotView)
signal slot_gui_input(slot: ItemSlotView, event: InputEvent)
signal drag_started(slot: ItemSlotView)
signal drop_received(target: ItemSlotView, drag_data: Dictionary)

const TOOLTIP_SCENE: PackedScene = preload("res://ui/common/item_tooltip.tscn")

@export var slot_size: Vector2 = Vector2(56, 56)
@export var show_key_label: bool = false
@export var enable_drag: bool = true
@export var show_comparison_tooltip: bool = true

## "bag" | "equip" | "hotbar" | "chest"
var slot_kind: StringName = &"bag"
var equip_slot: int = -1

var item: ItemData = null
var quantity: int = 0
var inventory_index: int = -1
var hotbar_index: int = -1
var is_selected: bool = false

@onready var icon_label: Label = %IconLabel
@onready var qty_label: Label = %QtyLabel
@onready var key_label: Label = %KeyLabel
@onready var button: Button = %Button


func _ready() -> void:
	custom_minimum_size = slot_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	if button:
		button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.focus_mode = Control.FOCUS_NONE
	gui_input.connect(_on_gui_input)
	_apply_style()
	refresh()


func setup(p_item: ItemData, p_quantity: int = 1, p_inventory_index: int = -1) -> void:
	item = p_item
	quantity = p_quantity
	inventory_index = p_inventory_index
	refresh()


func clear_slot() -> void:
	item = null
	quantity = 0
	refresh()


func set_selected(value: bool) -> void:
	is_selected = value
	_apply_style()


func set_key_text(text: String) -> void:
	show_key_label = not text.is_empty()
	if key_label != null:
		key_label.visible = show_key_label
		key_label.text = text


func refresh() -> void:
	if icon_label == null:
		return
	if item == null or quantity <= 0:
		icon_label.text = ""
		qty_label.text = ""
		tooltip_text = ""
		button.tooltip_text = ""
		modulate = Color(1, 1, 1, 0.8)
		_apply_style()
		return
	icon_label.text = _abbrev(item.display_name)
	qty_label.text = str(quantity) if quantity > 1 else ""
	# Non-empty text enables custom tooltip path.
	tooltip_text = item.display_name
	button.tooltip_text = ""
	modulate = Color.WHITE
	_apply_style()


func _make_custom_tooltip(_for_text: String) -> Object:
	if item == null:
		return null
	var tip := TOOLTIP_SCENE.instantiate() as ItemTooltipView
	tip.setup(item, quantity, show_comparison_tooltip and item is EquipmentData)
	return tip


func _get_drag_data(_at_position: Vector2) -> Variant:
	if not enable_drag or item == null or quantity <= 0:
		return null
	var preview := PanelContainer.new()
	preview.add_theme_stylebox_override("panel", UiStyle.slot_style(true, ItemData.get_rarity(item)))
	preview.custom_minimum_size = slot_size
	var label := Label.new()
	label.text = _abbrev(item.display_name)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", ItemData.get_rarity_color(item))
	preview.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_drag_preview(preview)
	drag_started.emit(self)
	return {
		"source": String(slot_kind),
		"bag_index": inventory_index,
		"equip_slot": equip_slot,
		"hotbar_index": hotbar_index,
		"item": item,
		"quantity": quantity,
	}


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if not enable_drag or typeof(data) != TYPE_DICTIONARY:
		return false
	return data.has("item") and data["item"] != null


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if typeof(data) != TYPE_DICTIONARY:
		return
	drop_received.emit(self, data as Dictionary)


func _abbrev(name_text: String) -> String:
	var cleaned: String = name_text.strip_edges()
	if cleaned.length() <= 3:
		return cleaned.to_upper()
	var parts: PackedStringArray = cleaned.split(" ", false)
	if parts.size() >= 2:
		return (parts[0].left(1) + parts[1].left(1)).to_upper()
	return cleaned.left(2).to_upper()


func _apply_style() -> void:
	var rarity := ItemData.ItemRarity.COMMON
	if item != null:
		rarity = ItemData.get_rarity(item)
	add_theme_stylebox_override("panel", UiStyle.slot_style(is_selected, rarity))
	if icon_label != null:
		icon_label.add_theme_color_override(
			"font_color",
			ItemData.rarity_color(rarity) if item != null else UiStyle.muted_color()
		)
	if qty_label != null:
		qty_label.add_theme_color_override("font_color", UiStyle.gold_color())
	if key_label != null:
		key_label.visible = show_key_label
		key_label.add_theme_color_override("font_color", UiStyle.muted_color())


func _on_gui_input(event: InputEvent) -> void:
	slot_gui_input.emit(self, event)
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		slot_pressed.emit(self)
		accept_event()
