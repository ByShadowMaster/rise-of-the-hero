extends VBoxContainer
## Gameplay settings with live apply and persistence via SettingsManager.

signal gameplay_changed

var _building: bool = false
var _status: Label


func _ready() -> void:
	add_theme_constant_override("separation", 12)
	_rebuild()
	if SettingsManager:
		SettingsManager.settings_changed.connect(_on_settings_changed)


func refresh_from_settings() -> void:
	_rebuild()


func _auto_save_labels() -> PackedStringArray:
	return PackedStringArray([
		tr("GAME_AUTO_SAVE_OFF"),
		tr("GAME_AUTO_SAVE_1M"),
		tr("GAME_AUTO_SAVE_5M"),
		tr("GAME_AUTO_SAVE_10M"),
	])


func _rebuild() -> void:
	_building = true
	for child in get_children():
		child.queue_free()

	_add_header(tr("GAME_CAMERA"))
	_add_slider_row(tr("GAME_FOV"), 60.0, 120.0, 1.0, SettingsManager.field_of_view, "%d°", _on_fov)
	_add_slider_row(
		tr("GAME_SENSITIVITY"),
		25.0,
		300.0,
		5.0,
		SettingsManager.mouse_sensitivity * 100.0,
		"%d%%",
		_on_sensitivity
	)
	_add_toggle_row(tr("GAME_INVERT_Y"), SettingsManager.invert_y, _on_invert_y)
	_add_toggle_row(tr("GAME_CAMERA_SHAKE"), SettingsManager.camera_shake, _on_camera_shake)

	_add_header(tr("GAME_HEADER"))
	_add_toggle_row(tr("GAME_DAMAGE_NUMBERS"), SettingsManager.show_damage_numbers, _on_damage_numbers)
	_add_toggle_row(tr("GAME_AUTO_LOOT"), SettingsManager.auto_loot, _on_auto_loot)
	_add_option_row(tr("GAME_AUTO_SAVE"), _auto_save_labels(), SettingsManager.auto_save_frequency, _on_auto_save)

	_add_header(tr("GAME_INTERFACE"))
	_add_language_row()
	_add_toggle_row(tr("GAME_LOADING_TIPS"), SettingsManager.show_loading_tips, _on_loading_tips)
	_add_toggle_row(tr("GAME_HUD_HINTS"), SettingsManager.show_hud_hints, _on_hud_hints)

	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.add_theme_color_override("font_color", UiStyle.gold_color())
	_status.add_theme_font_size_override("font_size", 12)
	_status.text = tr("GAME_STATUS")
	add_child(_status)

	_building = false


func _add_header(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", UiStyle.gold_color())
	label.add_theme_font_size_override("font_size", 16)
	add_child(label)


func _add_option_row(label_text: String, items: PackedStringArray, index: int, callback: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	add_child(row)
	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(180, 0)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_color_override("font_color", UiStyle.body_color())
	row.add_child(label)
	var option := OptionButton.new()
	option.focus_mode = Control.FOCUS_ALL
	option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for item in items:
		option.add_item(item)
	option.select(clampi(index, 0, items.size() - 1))
	option.item_selected.connect(callback)
	row.add_child(option)


func _add_language_row() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	add_child(row)
	var label := Label.new()
	label.text = tr("GAME_LANGUAGE")
	label.custom_minimum_size = Vector2(180, 0)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_color_override("font_color", UiStyle.body_color())
	row.add_child(label)
	var option := OptionButton.new()
	option.focus_mode = Control.FOCUS_ALL
	option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	option.add_item(tr("LANG_EN"))
	option.add_item(tr("LANG_ES"))
	option.select(clampi(SettingsManager.language, 0, 1))
	option.item_selected.connect(_on_language)
	row.add_child(option)
	var hint := Label.new()
	hint.text = tr("GAME_LANGUAGE_HINT")
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_color_override("font_color", UiStyle.muted_color())
	hint.add_theme_font_size_override("font_size", 11)
	add_child(hint)


func _add_toggle_row(label_text: String, value: bool, callback: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	add_child(row)
	var label := Label.new()
	label.text = label_text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_color_override("font_color", UiStyle.body_color())
	row.add_child(label)
	var check := CheckButton.new()
	check.button_pressed = value
	check.focus_mode = Control.FOCUS_ALL
	check.toggled.connect(callback)
	row.add_child(check)


func _add_slider_row(
	label_text: String,
	min_v: float,
	max_v: float,
	step: float,
	current: float,
	format: String,
	callback: Callable
) -> void:
	var title := Label.new()
	title.text = label_text
	title.add_theme_color_override("font_color", UiStyle.body_color())
	add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	add_child(row)
	var slider := HSlider.new()
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step
	slider.value = current
	slider.focus_mode = Control.FOCUS_ALL
	row.add_child(slider)
	var value_label := Label.new()
	value_label.custom_minimum_size = Vector2(56, 0)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.add_theme_color_override("font_color", UiStyle.muted_color())
	value_label.text = format % int(round(current))
	row.add_child(value_label)
	slider.value_changed.connect(func(v: float) -> void:
		value_label.text = format % int(round(v))
		callback.call(v)
	)


func _flash(text: String) -> void:
	if _status:
		_status.text = text


func _on_fov(value: float) -> void:
	if _building:
		return
	SettingsManager.set_field_of_view(value)
	_flash(tr("SETTINGS_APPLIED"))
	gameplay_changed.emit()


func _on_sensitivity(value: float) -> void:
	if _building:
		return
	SettingsManager.set_mouse_sensitivity(value / 100.0)
	_flash(tr("SETTINGS_APPLIED"))
	gameplay_changed.emit()


func _on_invert_y(value: bool) -> void:
	if _building:
		return
	SettingsManager.set_invert_y(value)
	_flash(tr("SETTINGS_APPLIED"))
	gameplay_changed.emit()


func _on_camera_shake(value: bool) -> void:
	if _building:
		return
	SettingsManager.set_camera_shake(value)
	_flash(tr("SETTINGS_APPLIED"))
	gameplay_changed.emit()


func _on_damage_numbers(value: bool) -> void:
	if _building:
		return
	SettingsManager.set_show_damage_numbers(value)
	_flash(tr("SETTINGS_APPLIED"))
	gameplay_changed.emit()


func _on_auto_loot(value: bool) -> void:
	if _building:
		return
	SettingsManager.set_auto_loot(value)
	_flash(tr("SETTINGS_APPLIED"))
	gameplay_changed.emit()


func _on_auto_save(index: int) -> void:
	if _building:
		return
	SettingsManager.set_auto_save_frequency(index)
	_flash(tr("SETTINGS_APPLIED"))
	gameplay_changed.emit()


func _on_loading_tips(value: bool) -> void:
	if _building:
		return
	SettingsManager.set_show_loading_tips(value)
	_flash(tr("SETTINGS_APPLIED"))
	gameplay_changed.emit()


func _on_hud_hints(value: bool) -> void:
	if _building:
		return
	SettingsManager.set_show_hud_hints(value)
	_flash(tr("SETTINGS_APPLIED"))
	gameplay_changed.emit()


func _on_language(index: int) -> void:
	if _building:
		return
	SettingsManager.set_language(index)
	# Rebuild is driven by settings_changed → _on_settings_changed.
	gameplay_changed.emit()


func _on_settings_changed(section: StringName) -> void:
	if section != &"general" and section != &"all":
		return
	if _building:
		return
	_rebuild()
	_flash(tr("GAME_LANGUAGE_SAVED"))
