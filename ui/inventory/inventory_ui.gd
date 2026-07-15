extends CanvasLayer
## Inventory panel with equipment slots, bag grid, and stat comparisons.

const SLOT_SCENE: PackedScene = preload("res://ui/common/item_slot.tscn")
const GRID_COLUMNS: int = 5

const EQUIP_ORDER: Array[EquipmentData.EquipmentSlot] = [
	EquipmentData.EquipmentSlot.HELMET,
	EquipmentData.EquipmentSlot.CHEST,
	EquipmentData.EquipmentSlot.GLOVES,
	EquipmentData.EquipmentSlot.BOOTS,
	EquipmentData.EquipmentSlot.WEAPON,
	EquipmentData.EquipmentSlot.SHIELD,
]

@onready var frame: PanelFrame = %PanelFrame
@onready var equipment_grid: GridContainer = %EquipmentGrid
@onready var stats_label: Label = %StatsLabel
@onready var bag_grid: GridContainer = %BagGrid
@onready var details_label: Label = %DetailsLabel
@onready var use_button: Button = %UseButton
@onready var equip_button: Button = %EquipButton
@onready var unequip_button: Button = %UnequipButton
@onready var hotbar_button: Button = %HotbarButton

var _is_open: bool = false
var _selected_index: int = -1
var _selected_equip_slot: int = -1
var _slot_views: Array[ItemSlotView] = []
var _equip_views: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	frame.set_frame_visible(false)
	frame.close_requested.connect(close)
	UiStyle.apply_button(use_button)
	UiStyle.apply_button(equip_button)
	UiStyle.apply_button(unequip_button)
	UiStyle.apply_button(hotbar_button)
	details_label.add_theme_color_override("font_color", UiStyle.body_color())
	stats_label.add_theme_color_override("font_color", UiStyle.title_color())
	use_button.pressed.connect(_on_use_pressed)
	equip_button.pressed.connect(_on_equip_pressed)
	unequip_button.pressed.connect(_on_unequip_pressed)
	hotbar_button.pressed.connect(_on_hotbar_pressed)
	InventoryManager.inventory_changed.connect(refresh)
	InventoryManager.gold_changed.connect(_on_gold_changed)
	InventoryManager.equipment_changed.connect(refresh)
	InventoryManager.weapon_equipped.connect(func(_w: WeaponData) -> void: refresh())
	_build_equipment_slots()
	_build_grid()
	_on_gold_changed(InventoryManager.gold)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_inventory"):
		toggle()
		get_viewport().set_input_as_handled()
	elif _is_open and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	if _is_open:
		close()
	else:
		open()


func open() -> void:
	_is_open = true
	frame.set_frame_visible(true)
	refresh()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if GameManager.current_state == GameManager.GameState.PLAYING:
		GameManager.current_state = GameManager.GameState.DIALOGUE
	EventBus.inventory_opened.emit()


func close() -> void:
	_is_open = false
	frame.set_frame_visible(false)
	if GameManager.current_state == GameManager.GameState.DIALOGUE:
		GameManager.current_state = GameManager.GameState.PLAYING
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	EventBus.inventory_closed.emit()


func refresh() -> void:
	_on_gold_changed(InventoryManager.gold)
	_refresh_equipment_slots()
	_refresh_stats()
	for i in InventoryManager.inventory.slots.size():
		if i >= _slot_views.size():
			break
		var view := _slot_views[i]
		var slot: InventorySlot = InventoryManager.inventory.slots[i]
		if slot.is_empty():
			view.clear_slot()
			view.inventory_index = i
		else:
			view.setup(slot.item, slot.quantity, i)
		view.set_selected(i == _selected_index and _selected_equip_slot < 0)
	_update_details()


func _build_equipment_slots() -> void:
	for child in equipment_grid.get_children():
		child.queue_free()
	_equip_views.clear()
	for slot in EQUIP_ORDER:
		var wrap := VBoxContainer.new()
		wrap.custom_minimum_size = Vector2(72, 0)
		var caption := Label.new()
		caption.text = EquipmentData.slot_label(slot)
		caption.add_theme_font_size_override("font_size", 11)
		caption.add_theme_color_override("font_color", UiStyle.muted_color())
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var view := SLOT_SCENE.instantiate() as ItemSlotView
		view.slot_size = Vector2(56, 56)
		view.inventory_index = -1 - int(slot)
		view.slot_pressed.connect(_on_equip_slot_pressed.bind(slot))
		wrap.add_child(caption)
		wrap.add_child(view)
		equipment_grid.add_child(wrap)
		_equip_views[int(slot)] = view


func _refresh_equipment_slots() -> void:
	for slot in EQUIP_ORDER:
		var view: ItemSlotView = _equip_views.get(int(slot))
		if view == null:
			continue
		var item := InventoryManager.get_equipped(slot)
		if item == null:
			view.clear_slot()
		else:
			view.setup(item, 1, -1)
		view.set_selected(_selected_equip_slot == int(slot))


func _refresh_stats() -> void:
	var player := _get_player()
	if player == null or player.stats == null:
		stats_label.text = "Stats unavailable"
		return
	var s := player.stats
	var b := InventoryManager.get_equipment_bonuses()
	stats_label.text = "ATK %d (+%d)  DEF %d (+%d)\nHP %d (+%d)  SPD %.1f (+%.1f)" % [
		s.attack,
		int(b.get("attack", 0)),
		s.defense,
		int(b.get("defense", 0)),
		s.max_health,
		int(b.get("max_health", 0)),
		s.move_speed,
		float(b.get("move_speed", 0.0)),
	]


func _build_grid() -> void:
	for child in bag_grid.get_children():
		child.queue_free()
	_slot_views.clear()
	bag_grid.columns = GRID_COLUMNS
	for i in InventoryManager.inventory.slots.size():
		var view := SLOT_SCENE.instantiate() as ItemSlotView
		view.inventory_index = i
		view.slot_pressed.connect(_on_slot_pressed)
		bag_grid.add_child(view)
		_slot_views.append(view)


func _on_slot_pressed(slot: ItemSlotView) -> void:
	_selected_index = slot.inventory_index
	_selected_equip_slot = -1
	refresh()


func _on_equip_slot_pressed(slot_view: ItemSlotView, slot: EquipmentData.EquipmentSlot) -> void:
	_selected_index = -1
	_selected_equip_slot = int(slot)
	refresh()


func _update_details() -> void:
	use_button.disabled = true
	equip_button.disabled = true
	unequip_button.disabled = true
	hotbar_button.disabled = true
	if _selected_equip_slot >= 0:
		_update_equipped_details(_selected_equip_slot as EquipmentData.EquipmentSlot)
		return
	var item := _get_selected_item()
	hotbar_button.disabled = item == null
	if item == null:
		details_label.text = "Select an item to inspect or equip."
		return
	var lines: PackedStringArray = PackedStringArray()
	lines.append(item.display_name)
	if item is EquipmentData:
		var gear := item as EquipmentData
		lines.append(
			"%s · %s" % [
				EquipmentData.rarity_label(gear.rarity),
				EquipmentData.slot_label(gear.equipment_slot),
			]
		)
		lines.append_array(_equipment_stat_lines(gear))
		lines.append_array(_comparison_lines(gear))
		equip_button.disabled = false
		use_button.disabled = false
		use_button.text = "Equip"
	elif item is PotionData:
		lines.append("Type: Potion")
		lines.append("Heals: %d HP" % (item as PotionData).effect_value)
		use_button.disabled = false
		use_button.text = "Use"
	else:
		lines.append("Type: %s" % InventoryManager.get_item_type_label(item))
		if not item.description.is_empty():
			lines.append(item.description)
		use_button.text = "Use"
	if not item.description.is_empty() and item is EquipmentData:
		lines.append(item.description)
	details_label.text = "\n".join(lines)
	if item is EquipmentData:
		details_label.add_theme_color_override(
			"font_color",
			EquipmentData.rarity_color((item as EquipmentData).rarity)
		)
	else:
		details_label.add_theme_color_override("font_color", UiStyle.body_color())


func _update_equipped_details(slot: EquipmentData.EquipmentSlot) -> void:
	var item := InventoryManager.get_equipped(slot)
	unequip_button.disabled = item == null
	if item == null:
		details_label.text = "%s slot empty." % EquipmentData.slot_label(slot)
		details_label.add_theme_color_override("font_color", UiStyle.muted_color())
		return
	var lines: PackedStringArray = PackedStringArray()
	lines.append("Equipped: %s" % item.display_name)
	lines.append(
		"%s · %s" % [
			EquipmentData.rarity_label(item.rarity),
			EquipmentData.slot_label(item.equipment_slot),
		]
	)
	lines.append_array(_equipment_stat_lines(item))
	details_label.text = "\n".join(lines)
	details_label.add_theme_color_override("font_color", EquipmentData.rarity_color(item.rarity))


func _equipment_stat_lines(gear: EquipmentData) -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	var attack := gear.attack_bonus
	if gear is WeaponData:
		attack = (gear as WeaponData).get_weapon_damage()
		lines.append("Damage: %d" % attack)
		lines.append("Swing rate: %.2fs" % gear.attack_cooldown)
	else:
		if attack != 0:
			lines.append("Attack: %+d" % attack)
	if gear.defense_bonus != 0:
		lines.append("Defense: %+d" % gear.defense_bonus)
	if gear.max_health_bonus != 0:
		lines.append("Max HP: %+d" % gear.max_health_bonus)
	if not is_zero_approx(gear.move_speed_bonus):
		lines.append("Move Speed: %+.2f" % gear.move_speed_bonus)
	if gear.equipment_slot == EquipmentData.EquipmentSlot.SHIELD:
		lines.append("Block: %d%%" % int(round(gear.block_damage_reduction * 100.0)))
	return lines


func _comparison_lines(gear: EquipmentData) -> PackedStringArray:
	var compare := InventoryManager.compare_with_equipped(gear)
	if compare.is_empty():
		return PackedStringArray()
	var lines: PackedStringArray = PackedStringArray(["--- vs equipped ---"])
	for key in ["attack", "defense", "max_health", "move_speed"]:
		var entry: Dictionary = compare.get(key, {})
		if entry.is_empty():
			continue
		var delta = entry.get("delta", 0)
		var current = entry.get("current", 0)
		var next = entry.get("next", 0)
		if key == "move_speed":
			if is_zero_approx(float(current)) and is_zero_approx(float(next)):
				continue
			lines.append(
				"SPD %.2f → %.2f (%s)" % [
					float(current),
					float(next),
					_fmt_delta_float(float(delta)),
				]
			)
		else:
			if int(current) == 0 and int(next) == 0:
				continue
			lines.append(
				"%s %d → %d (%s)" % [
					key.to_upper().replace("MAX_HEALTH", "HP"),
					int(current),
					int(next),
					_fmt_delta_int(int(delta)),
				]
			)
	return lines


func _fmt_delta_int(delta: int) -> String:
	if delta > 0:
		return "+%d" % delta
	return str(delta)


func _fmt_delta_float(delta: float) -> String:
	if delta > 0.0:
		return "%+.2f" % delta
	return "%.2f" % delta


func _get_selected_item() -> ItemData:
	var slot := InventoryManager.get_slot(_selected_index)
	if slot == null or slot.is_empty():
		return null
	return slot.item


func _on_use_pressed() -> void:
	if InventoryManager.use_item_from_slot(_selected_index):
		refresh()


func _on_equip_pressed() -> void:
	if InventoryManager.equip_from_slot(_selected_index):
		refresh()


func _on_unequip_pressed() -> void:
	if _selected_equip_slot < 0:
		return
	if InventoryManager.unequip_slot(_selected_equip_slot as EquipmentData.EquipmentSlot):
		refresh()


func _on_hotbar_pressed() -> void:
	var item := _get_selected_item()
	if item == null:
		return
	var slot_index: int = InventoryManager.assign_item_to_hotbar(item)
	EventBus.notice.emit("Assigned %s to hotbar %d" % [item.display_name, slot_index + 1])


func _on_gold_changed(amount: int) -> void:
	frame.set_gold(amount)


func _get_player() -> PlayerController:
	var tree := get_tree()
	if tree == null:
		return null
	for node in tree.get_nodes_in_group("player"):
		if node is PlayerController:
			return node as PlayerController
	return null
