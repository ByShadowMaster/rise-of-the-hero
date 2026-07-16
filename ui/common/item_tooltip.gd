class_name ItemTooltipView
extends PanelContainer
## Rich item tooltip with rarity coloring and optional equip comparison.


func setup(item: ItemData, quantity: int = 1, show_comparison: bool = true) -> void:
	add_theme_stylebox_override("panel", UiStyle.tooltip_style())
	custom_minimum_size = Vector2(240, 0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	for child in get_children():
		child.queue_free()

	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 4)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stack)

	if item == null:
		_add_label(stack, "Empty", UiStyle.muted_color(), 13)
		return

	var rarity := ItemData.get_rarity(item)
	var rarity_col := ItemData.rarity_color(rarity)
	_add_label(stack, item.display_name, rarity_col, 15)
	var meta := ItemData.rarity_label(rarity)
	if quantity > 1:
		meta += "  ·  x%d" % quantity
	meta += "  ·  %s" % InventoryManager.get_item_type_label(item)
	_add_label(stack, meta, rarity_col.darkened(0.15), 11)

	if not item.description.is_empty():
		_add_label(stack, item.description, UiStyle.body_color(), 12)

	if item is PotionData:
		_add_label(stack, "Restores %d HP" % (item as PotionData).effect_value, UiStyle.compare_up_color(), 12)

	if item is EquipmentData:
		var gear := item as EquipmentData
		_add_label(stack, EquipmentData.slot_label(gear.equipment_slot), UiStyle.muted_color(), 11)
		for line in _stat_lines(gear):
			_add_label(stack, line, UiStyle.body_color(), 12)
		if show_comparison:
			_add_comparison(stack, gear)

	if item.sell_value > 0:
		_add_label(stack, "Sell  %dg" % item.sell_value, UiStyle.gold_color(), 11)


func _stat_lines(gear: EquipmentData) -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	if gear is WeaponData:
		lines.append("Damage  %d" % (gear as WeaponData).get_weapon_damage())
		lines.append("Swing  %.2fs" % gear.attack_cooldown)
	elif gear.attack_bonus != 0:
		lines.append("Attack  %+d" % gear.attack_bonus)
	if gear.defense_bonus != 0:
		lines.append("Defense  %+d" % gear.defense_bonus)
	if gear.max_health_bonus != 0:
		lines.append("Max HP  %+d" % gear.max_health_bonus)
	if not is_zero_approx(gear.move_speed_bonus):
		lines.append("Speed  %+.2f" % gear.move_speed_bonus)
	if gear.equipment_slot == EquipmentData.EquipmentSlot.SHIELD:
		lines.append("Block  %d%%" % int(round(gear.block_damage_reduction * 100.0)))
	return lines


func _add_comparison(stack: VBoxContainer, gear: EquipmentData) -> void:
	var compare := InventoryManager.compare_with_equipped(gear)
	if compare.is_empty():
		return
	var current := InventoryManager.get_equipped(gear.equipment_slot)
	if current == null:
		_add_label(stack, "Not equipped — new slot", UiStyle.muted_color(), 11)
	else:
		_add_label(stack, "vs  %s" % current.display_name, UiStyle.muted_color(), 11)
	for key: String in ["attack", "defense", "max_health", "move_speed"]:
		var entry: Dictionary = compare.get(key, {})
		if entry.is_empty():
			continue
		var delta = entry.get("delta", 0)
		var label_name: String = key.to_upper().replace("MAX_HEALTH", "HP").replace("MOVE_SPEED", "SPD")
		var text: String
		var color: Color
		if key == "move_speed":
			var d := float(delta)
			if is_zero_approx(d) and is_zero_approx(float(entry.get("current", 0))) and is_zero_approx(float(entry.get("next", 0))):
				continue
			text = "%s  %+.2f" % [label_name, d]
			color = UiStyle.compare_up_color() if d > 0.0 else (UiStyle.compare_down_color() if d < 0.0 else UiStyle.compare_neutral_color())
		else:
			var d_i := int(delta)
			if d_i == 0 and int(entry.get("current", 0)) == 0 and int(entry.get("next", 0)) == 0:
				continue
			text = "%s  %+d" % [label_name, d_i]
			color = UiStyle.compare_up_color() if d_i > 0 else (UiStyle.compare_down_color() if d_i < 0 else UiStyle.compare_neutral_color())
		_add_label(stack, text, color, 12)


func _add_label(parent: Control, text: String, color: Color, size: int) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", size)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
