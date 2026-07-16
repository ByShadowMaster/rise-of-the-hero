extends CanvasLayer
## Modern fantasy inventory: equipment, bag, stats, tooltips, drag-drop, comparison.

const SLOT_SCENE: PackedScene = preload("res://ui/common/item_slot.tscn")
const GRID_COLUMNS: int = 6

const EQUIP_ORDER: Array[EquipmentData.EquipmentSlot] = [
	EquipmentData.EquipmentSlot.HELMET,
	EquipmentData.EquipmentSlot.CHEST,
	EquipmentData.EquipmentSlot.GLOVES,
	EquipmentData.EquipmentSlot.BOOTS,
	EquipmentData.EquipmentSlot.WEAPON,
	EquipmentData.EquipmentSlot.SHIELD,
]

@onready var frame: PanelFrame = %PanelFrame
@onready var equip_column: PanelContainer = %EquipColumn
@onready var bag_column: PanelContainer = %BagColumn
@onready var inspect_column: PanelContainer = %InspectColumn
@onready var equipment_grid: GridContainer = %EquipmentGrid
@onready var stats_box: VBoxContainer = %StatsBox
@onready var bag_grid: GridContainer = %BagGrid
@onready var details_label: RichTextLabel = %DetailsLabel
@onready var compare_label: RichTextLabel = %CompareLabel
@onready var use_button: Button = %UseButton
@onready var equip_button: Button = %EquipButton
@onready var unequip_button: Button = %UnequipButton
@onready var hotbar_button: Button = %HotbarButton

var _is_open: bool = false
var _selected_index: int = -1
var _selected_equip_slot: int = -1
var _slot_views: Array[ItemSlotView] = []
var _equip_views: Dictionary = {}
var _stat_labels: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	frame.set_frame_visible(false)
	frame.close_requested.connect(close)
	frame.set_title("Inventory")
	_style_columns()
	UiStyle.apply_button(use_button)
	UiStyle.apply_button(equip_button)
	UiStyle.apply_button(unequip_button)
	UiStyle.apply_button(hotbar_button)
	details_label.add_theme_color_override("default_color", UiStyle.body_color())
	compare_label.add_theme_color_override("default_color", UiStyle.muted_color())
	use_button.pressed.connect(_on_use_pressed)
	equip_button.pressed.connect(_on_equip_pressed)
	unequip_button.pressed.connect(_on_unequip_pressed)
	hotbar_button.pressed.connect(_on_hotbar_pressed)
	InventoryManager.inventory_changed.connect(refresh)
	InventoryManager.gold_changed.connect(_on_gold_changed)
	InventoryManager.equipment_changed.connect(refresh)
	InventoryManager.weapon_equipped.connect(func(_w: WeaponData) -> void: refresh())
	_build_stats_rows()
	_build_equipment_slots()
	_build_grid()
	_on_gold_changed(InventoryManager.gold)


func _style_columns() -> void:
	equip_column.add_theme_stylebox_override("panel", UiStyle.inventory_panel_style())
	bag_column.add_theme_stylebox_override("panel", UiStyle.inventory_panel_style())
	inspect_column.add_theme_stylebox_override("panel", UiStyle.inventory_panel_style())
	_tint_section_labels(equip_column)
	_tint_section_labels(bag_column)
	_tint_section_labels(inspect_column)


func _tint_section_labels(root_node: Node) -> void:
	for child in root_node.find_children("*", "Label", true, false):
		var label := child as Label
		if label == null:
			continue
		if label.text in ["EQUIPMENT", "BAG", "CHARACTER", "INSPECT"]:
			label.add_theme_color_override("font_color", UiStyle.gold_color())
		elif label.text.begins_with("Drag"):
			label.add_theme_color_override("font_color", UiStyle.muted_color())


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
	_apply_panel_size()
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


func _apply_panel_size() -> void:
	if frame.panel == null:
		return
	frame.panel.offset_left = -500.0
	frame.panel.offset_right = 500.0
	frame.panel.offset_top = -300.0
	frame.panel.offset_bottom = 300.0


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


func _build_stats_rows() -> void:
	for child in stats_box.get_children():
		child.queue_free()
	_stat_labels.clear()
	for key in ["level", "attack", "defense", "max_health", "move_speed"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var name_l := Label.new()
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_l.add_theme_font_size_override("font_size", 12)
		name_l.add_theme_color_override("font_color", UiStyle.muted_color())
		name_l.text = _stat_title(key)
		var value_l := Label.new()
		value_l.add_theme_font_size_override("font_size", 12)
		value_l.add_theme_color_override("font_color", UiStyle.title_color())
		value_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value_l.text = "—"
		row.add_child(name_l)
		row.add_child(value_l)
		stats_box.add_child(row)
		_stat_labels[key] = value_l


func _stat_title(key: String) -> String:
	match key:
		"level":
			return "Level"
		"attack":
			return "Attack"
		"defense":
			return "Defense"
		"max_health":
			return "Max HP"
		"move_speed":
			return "Speed"
		_:
			return key.capitalize()


func _build_equipment_slots() -> void:
	for child in equipment_grid.get_children():
		child.queue_free()
	_equip_views.clear()
	for slot in EQUIP_ORDER:
		var wrap := VBoxContainer.new()
		wrap.custom_minimum_size = Vector2(88, 0)
		wrap.add_theme_constant_override("separation", 2)
		var caption := Label.new()
		caption.text = _short_slot_label(slot)
		caption.add_theme_font_size_override("font_size", 10)
		caption.add_theme_color_override("font_color", UiStyle.muted_color())
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var view := SLOT_SCENE.instantiate() as ItemSlotView
		view.slot_size = Vector2(52, 52)
		view.custom_minimum_size = Vector2(52, 52)
		view.slot_kind = &"equip"
		view.equip_slot = int(slot)
		view.inventory_index = -1
		view.enable_drag = true
		view.show_comparison_tooltip = false
		view.slot_pressed.connect(_on_equip_slot_pressed.bind(slot))
		view.drop_received.connect(_on_slot_drop)
		wrap.add_child(caption)
		wrap.add_child(view)
		equipment_grid.add_child(wrap)
		_equip_views[int(slot)] = view


func _short_slot_label(slot: EquipmentData.EquipmentSlot) -> String:
	match slot:
		EquipmentData.EquipmentSlot.HELMET:
			return "Helm"
		EquipmentData.EquipmentSlot.CHEST:
			return "Chest"
		EquipmentData.EquipmentSlot.GLOVES:
			return "Gloves"
		EquipmentData.EquipmentSlot.BOOTS:
			return "Boots"
		EquipmentData.EquipmentSlot.WEAPON:
			return "Weapon"
		EquipmentData.EquipmentSlot.SHIELD:
			return "Shield"
		_:
			return "Gear"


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
		view.equip_slot = int(slot)
		view.slot_kind = &"equip"
		view.set_selected(_selected_equip_slot == int(slot))


func _refresh_stats() -> void:
	var player := _get_player()
	var b := InventoryManager.get_equipment_bonuses()
	if player == null or player.stats == null:
		for key in _stat_labels.keys():
			(_stat_labels[key] as Label).text = "—"
		return
	var s := player.stats
	(_stat_labels["level"] as Label).text = str(s.level)
	(_stat_labels["attack"] as Label).text = "%d (+%d)" % [s.attack, int(b.get("attack", 0))]
	(_stat_labels["defense"] as Label).text = "%d (+%d)" % [s.defense, int(b.get("defense", 0))]
	(_stat_labels["max_health"] as Label).text = "%d (+%d)" % [s.max_health, int(b.get("max_health", 0))]
	(_stat_labels["move_speed"] as Label).text = "%.1f (+%.1f)" % [s.move_speed, float(b.get("move_speed", 0.0))]


func _build_grid() -> void:
	for child in bag_grid.get_children():
		child.queue_free()
	_slot_views.clear()
	bag_grid.columns = GRID_COLUMNS
	for i in InventoryManager.inventory.slots.size():
		var view := SLOT_SCENE.instantiate() as ItemSlotView
		view.slot_size = Vector2(48, 48)
		view.custom_minimum_size = Vector2(48, 48)
		view.inventory_index = i
		view.slot_kind = &"bag"
		view.enable_drag = true
		view.show_comparison_tooltip = true
		view.slot_pressed.connect(_on_slot_pressed)
		view.drop_received.connect(_on_slot_drop)
		bag_grid.add_child(view)
		_slot_views.append(view)


func _on_slot_pressed(slot: ItemSlotView) -> void:
	_selected_index = slot.inventory_index
	_selected_equip_slot = -1
	refresh()


func _on_equip_slot_pressed(_slot_view: ItemSlotView, slot: EquipmentData.EquipmentSlot) -> void:
	_selected_index = -1
	_selected_equip_slot = int(slot)
	refresh()


func _on_slot_drop(target: ItemSlotView, data: Dictionary) -> void:
	var source: String = str(data.get("source", ""))
	var from_bag: int = int(data.get("bag_index", -1))
	var from_equip: int = int(data.get("equip_slot", -1))

	if target.slot_kind == &"bag":
		if source == "bag" and from_bag >= 0:
			InventoryManager.swap_bag_slots(from_bag, target.inventory_index)
			_selected_index = target.inventory_index
			_selected_equip_slot = -1
		elif source == "equip" and from_equip >= 0:
			InventoryManager.try_unequip_to_bag_index(
				from_equip as EquipmentData.EquipmentSlot,
				target.inventory_index
			)
			_selected_index = target.inventory_index
			_selected_equip_slot = -1
	elif target.slot_kind == &"equip":
		if source == "bag" and from_bag >= 0:
			InventoryManager.try_equip_to_slot(
				from_bag,
				target.equip_slot as EquipmentData.EquipmentSlot
			)
			_selected_equip_slot = target.equip_slot
			_selected_index = -1
		elif source == "equip" and from_equip >= 0 and from_equip == target.equip_slot:
			pass
	refresh()


func _update_details() -> void:
	use_button.disabled = true
	equip_button.disabled = true
	unequip_button.disabled = true
	hotbar_button.disabled = true
	compare_label.text = ""
	if _selected_equip_slot >= 0:
		_update_equipped_details(_selected_equip_slot as EquipmentData.EquipmentSlot)
		return
	var item := _get_selected_item()
	hotbar_button.disabled = item == null
	if item == null:
		details_label.text = "[color=#a69885]Select an item to inspect.[/color]"
		return
	details_label.text = _format_item_details(item)
	if item is EquipmentData:
		equip_button.disabled = false
		use_button.disabled = false
		use_button.text = "Equip"
		compare_label.text = _format_comparison(item as EquipmentData)
	elif item is PotionData:
		use_button.disabled = false
		use_button.text = "Use"
	else:
		use_button.text = "Use"


func _update_equipped_details(slot: EquipmentData.EquipmentSlot) -> void:
	var item := InventoryManager.get_equipped(slot)
	unequip_button.disabled = item == null
	if item == null:
		details_label.text = "[color=#a69885]%s slot empty.[/color]" % EquipmentData.slot_label(slot)
		return
	details_label.text = _format_item_details(item)
	compare_label.text = "[color=#a69885]Currently equipped[/color]"


func _format_item_details(item: ItemData) -> String:
	var rarity := ItemData.get_rarity(item)
	var col := ItemData.rarity_color(rarity)
	var hex := col.to_html(false)
	var lines: PackedStringArray = PackedStringArray()
	lines.append("[color=#%s][b]%s[/b][/color]" % [hex, item.display_name])
	lines.append(
		"[color=#%s]%s[/color]  ·  %s" % [
			hex,
			ItemData.rarity_label(rarity),
			InventoryManager.get_item_type_label(item),
		]
	)
	if item is EquipmentData:
		var gear := item as EquipmentData
		for line in _equipment_stat_lines(gear):
			lines.append(line)
	elif item is PotionData:
		lines.append("Restores [color=#73d980]%d HP[/color]" % (item as PotionData).effect_value)
	if not item.description.is_empty():
		lines.append("[color=#a69885]%s[/color]" % item.description)
	if item.sell_value > 0:
		lines.append("[color=#f2d159]Sell %dg[/color]" % item.sell_value)
	return "\n".join(lines)


func _equipment_stat_lines(gear: EquipmentData) -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	if gear is WeaponData:
		lines.append("Damage  [b]%d[/b]" % (gear as WeaponData).get_weapon_damage())
		lines.append("Swing  %.2fs" % gear.attack_cooldown)
	elif gear.attack_bonus != 0:
		lines.append("Attack  [b]%+d[/b]" % gear.attack_bonus)
	if gear.defense_bonus != 0:
		lines.append("Defense  [b]%+d[/b]" % gear.defense_bonus)
	if gear.max_health_bonus != 0:
		lines.append("Max HP  [b]%+d[/b]" % gear.max_health_bonus)
	if not is_zero_approx(gear.move_speed_bonus):
		lines.append("Speed  [b]%+.2f[/b]" % gear.move_speed_bonus)
	if gear.equipment_slot == EquipmentData.EquipmentSlot.SHIELD:
		lines.append("Block  %d%%" % int(round(gear.block_damage_reduction * 100.0)))
	return lines


func _format_comparison(gear: EquipmentData) -> String:
	var compare := InventoryManager.compare_with_equipped(gear)
	if compare.is_empty():
		return ""
	var current := InventoryManager.get_equipped(gear.equipment_slot)
	var lines: PackedStringArray = PackedStringArray()
	if current == null:
		lines.append("[color=#a69885]Comparison · empty slot[/color]")
	else:
		lines.append("[color=#a69885]vs %s[/color]" % current.display_name)
	for key: String in ["attack", "defense", "max_health", "move_speed"]:
		var entry: Dictionary = compare.get(key, {})
		if entry.is_empty():
			continue
		var label_name: String = key.to_upper().replace("MAX_HEALTH", "HP").replace("MOVE_SPEED", "SPD")
		if key == "move_speed":
			var d := float(entry.get("delta", 0.0))
			if is_zero_approx(d) and is_zero_approx(float(entry.get("current", 0))) and is_zero_approx(float(entry.get("next", 0))):
				continue
			var col := "73d980" if d > 0.0 else ("e65952" if d < 0.0 else "a69885")
			lines.append(
				"%s  %.2f → %.2f  ([color=#%s]%+.2f[/color])" % [
					label_name,
					float(entry.get("current", 0.0)),
					float(entry.get("next", 0.0)),
					col,
					d,
				]
			)
		else:
			var d_i := int(entry.get("delta", 0))
			if d_i == 0 and int(entry.get("current", 0)) == 0 and int(entry.get("next", 0)) == 0:
				continue
			var col2 := "73d980" if d_i > 0 else ("e65952" if d_i < 0 else "a69885")
			lines.append(
				"%s  %d → %d  ([color=#%s]%+d[/color])" % [
					label_name,
					int(entry.get("current", 0)),
					int(entry.get("next", 0)),
					col2,
					d_i,
				]
			)
	return "\n".join(lines)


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
