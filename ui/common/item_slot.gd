class_name ItemSlotView
extends PanelContainer
## Reusable inventory / hotbar / chest item slot (Control only).

signal slot_pressed(slot: ItemSlotView)
signal slot_gui_input(slot: ItemSlotView, event: InputEvent)

@export var slot_size: Vector2 = Vector2(56, 56)
@export var show_key_label: bool = false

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
	button.pressed.connect(func() -> void: slot_pressed.emit(self))
	button.gui_input.connect(_on_button_gui_input)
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
	inventory_index = -1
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
		button.tooltip_text = ""
		modulate = Color(1, 1, 1, 0.85)
		_apply_style()
		return
	icon_label.text = _abbrev(item.display_name)
	qty_label.text = str(quantity) if quantity > 1 else ""
	var rarity := ItemData.get_rarity(item)
	button.tooltip_text = "%s · %s x%d" % [
		ItemData.rarity_label(rarity),
		item.display_name,
		quantity,
	]
	modulate = Color.WHITE
	_apply_style()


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
			ItemData.rarity_color(rarity) if item != null else UiStyle.title_color()
		)
	if qty_label != null:
		qty_label.add_theme_color_override("font_color", UiStyle.gold_color())
	if key_label != null:
		key_label.visible = show_key_label
		key_label.add_theme_color_override("font_color", UiStyle.muted_color())


func _on_button_gui_input(event: InputEvent) -> void:
	slot_gui_input.emit(self, event)
