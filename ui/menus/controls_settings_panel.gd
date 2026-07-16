extends VBoxContainer
## Controls settings: list bindings, rebind keys/buttons, auto-save via SettingsManager.

signal bindings_changed
signal rebind_listening_changed(listening: bool)

var _building: bool = false
var _binding_buttons: Dictionary = {}
var _rebind_action: String = ""
var _rebind_button: Button
var _status: Label


func _ready() -> void:
	add_theme_constant_override("separation", 12)
	_rebuild()
	set_process_input(false)
	if SettingsManager:
		SettingsManager.settings_changed.connect(_on_settings_changed)


func refresh_from_settings() -> void:
	_cancel_rebind()
	_rebuild()


func is_rebinding() -> bool:
	return _rebind_action != ""


func cancel_rebind() -> void:
	_cancel_rebind()


func _rebuild() -> void:
	_building = true
	_cancel_rebind()
	for child in get_children():
		child.queue_free()
	_binding_buttons.clear()

	_add_header(tr("CTRL_CONTROLLER"))
	_add_toggle_row(tr("CTRL_VIBRATION"), SettingsManager.controller_vibration, _on_vibration)

	_add_header(tr("CTRL_BINDINGS"))
	var hint := Label.new()
	hint.text = tr("CTRL_REBIND_HINT")
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_color_override("font_color", UiStyle.muted_color())
	hint.add_theme_font_size_override("font_size", 12)
	add_child(hint)

	for action in SettingsManager.REBINDABLE_ACTIONS:
		_add_binding_row(action)

	var reset := Button.new()
	reset.text = tr("CTRL_RESET")
	reset.focus_mode = Control.FOCUS_ALL
	UiStyle.apply_button(reset)
	reset.pressed.connect(_on_reset_defaults)
	add_child(reset)

	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.add_theme_color_override("font_color", UiStyle.gold_color())
	_status.add_theme_font_size_override("font_size", 12)
	_status.text = tr("CTRL_SAVED")
	add_child(_status)

	_building = false


func _add_header(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", UiStyle.gold_color())
	label.add_theme_font_size_override("font_size", 16)
	add_child(label)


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


func _add_binding_row(action: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	add_child(row)
	var label := Label.new()
	label.text = SettingsManager.action_display_name(action)
	label.custom_minimum_size = Vector2(180, 0)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_color_override("font_color", UiStyle.body_color())
	row.add_child(label)
	var btn := Button.new()
	btn.focus_mode = Control.FOCUS_ALL
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.text = SettingsManager.binding_label(action)
	btn.custom_minimum_size = Vector2(160, 0)
	UiStyle.apply_button(btn)
	btn.pressed.connect(_begin_rebind.bind(action, btn))
	row.add_child(btn)
	_binding_buttons[action] = btn


func _begin_rebind(action: String, button: Button) -> void:
	_cancel_rebind()
	_rebind_action = action
	_rebind_button = button
	button.text = tr("CTRL_PRESS_KEY")
	_flash(tr("CTRL_LISTENING"))
	set_process_input(true)
	rebind_listening_changed.emit(true)


func _finish_rebind() -> void:
	var action := _rebind_action
	_rebind_action = ""
	set_process_input(false)
	rebind_listening_changed.emit(false)
	_refresh_all_binding_labels()
	_rebind_button = null
	_flash(tr("CTRL_SAVED_ACTION") % SettingsManager.action_display_name(action))
	bindings_changed.emit()


func _cancel_rebind() -> void:
	if _rebind_action == "":
		return
	var action := _rebind_action
	_rebind_action = ""
	set_process_input(false)
	rebind_listening_changed.emit(false)
	if _rebind_button:
		_rebind_button.text = SettingsManager.binding_label(action)
	_rebind_button = null


func _refresh_all_binding_labels() -> void:
	for action in _binding_buttons.keys():
		var btn: Button = _binding_buttons[action]
		if btn:
			btn.text = SettingsManager.binding_label(String(action))


func _input(event: InputEvent) -> void:
	if _rebind_action == "":
		return
	if event.is_action_pressed("ui_cancel"):
		_cancel_rebind()
		_flash(tr("CTRL_CANCELLED"))
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		SettingsManager.rebind_action(_rebind_action, event)
		_finish_rebind()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed:
		SettingsManager.rebind_action(_rebind_action, event)
		_finish_rebind()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadButton and event.pressed:
		SettingsManager.rebind_action(_rebind_action, event)
		_finish_rebind()
		get_viewport().set_input_as_handled()


func _on_vibration(value: bool) -> void:
	if _building:
		return
	SettingsManager.set_controller_vibration(value)
	_flash(tr("CTRL_SAVED_FLASH"))


func _on_reset_defaults() -> void:
	_cancel_rebind()
	SettingsManager.reset_bindings_to_defaults()
	_rebuild()
	_flash(tr("CTRL_DEFAULTS"))
	bindings_changed.emit()


func _flash(text: String) -> void:
	if _status:
		_status.text = text


func _on_settings_changed(section: StringName) -> void:
	if section == &"general" or section == &"all":
		if not _building and _rebind_action == "" and is_inside_tree():
			_rebuild()
		return
	if section != &"controls":
		return
	if _building or _rebind_action != "" or not is_inside_tree():
		return
	_refresh_all_binding_labels()


func _exit_tree() -> void:
	_cancel_rebind()
