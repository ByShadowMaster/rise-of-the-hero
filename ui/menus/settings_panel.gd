extends Control
## Complete tabbed settings menu. Changes apply and save immediately via SettingsManager.

signal closed

enum Tab { GRAPHICS, AUDIO, GAMEPLAY, CONTROLS }

const TAB_KEYS: PackedStringArray = [
	"SETTINGS_TAB_GRAPHICS",
	"SETTINGS_TAB_AUDIO",
	"SETTINGS_TAB_GAMEPLAY",
	"SETTINGS_TAB_CONTROLS",
]
const AudioSettingsPanelScene := preload("res://ui/menus/audio_settings_panel.tscn")
const GraphicsSettingsPanelScene := preload("res://ui/menus/graphics_settings_panel.tscn")
const GameplaySettingsPanelScene := preload("res://ui/menus/gameplay_settings_panel.tscn")
const ControlsSettingsPanelScene := preload("res://ui/menus/controls_settings_panel.tscn")

@onready var root: Control = %Root
@onready var panel: PanelContainer = %Panel
@onready var title_label: Label = %TitleLabel
@onready var tab_box: HBoxContainer = %TabBox
@onready var content: VBoxContainer = %Content
@onready var scroll: ScrollContainer = %Scroll
@onready var back_button: Button = %BackButton
@onready var status_label: Label = %StatusLabel

var _tab_buttons: Array[Button] = []
var _current_tab: Tab = Tab.GRAPHICS
var _controls_panel: Node = null
var _building: bool = false


func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_style()
	_apply_chrome_text()
	_build_tabs()
	back_button.pressed.connect(close)
	UiStyle.apply_button(back_button)
	set_process_unhandled_input(false)
	if SettingsManager:
		SettingsManager.settings_changed.connect(_on_settings_changed)


func open() -> void:
	visible = true
	set_process_unhandled_input(true)
	_apply_chrome_text()
	_build_tabs()
	_cancel_controls_rebind()
	_show_tab(_current_tab)
	root.modulate.a = 0.0
	panel.scale = Vector2(0.97, 0.97)
	await get_tree().process_frame
	panel.pivot_offset = panel.size * 0.5
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(root, "modulate:a", 1.0, 0.18)
	tween.tween_property(panel, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await get_tree().process_frame
	if not _tab_buttons.is_empty():
		_tab_buttons[int(_current_tab)].grab_focus()
	_flash_status(tr("SETTINGS_AUTO_SAVE"))


func close() -> void:
	_cancel_controls_rebind()
	set_process_unhandled_input(false)
	var tween := create_tween()
	tween.tween_property(root, "modulate:a", 0.0, 0.12)
	await tween.finished
	visible = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if _is_controls_rebinding():
		return
	if event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _apply_chrome_text() -> void:
	title_label.text = tr("SETTINGS_TITLE")
	back_button.text = tr("SETTINGS_BACK")


func _build_tabs() -> void:
	for child in tab_box.get_children():
		child.queue_free()
	_tab_buttons.clear()
	for i in TAB_KEYS.size():
		var btn := Button.new()
		btn.text = tr(TAB_KEYS[i])
		btn.toggle_mode = true
		btn.focus_mode = Control.FOCUS_ALL
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiStyle.apply_button(btn)
		btn.pressed.connect(_on_tab_pressed.bind(i))
		tab_box.add_child(btn)
		_tab_buttons.append(btn)
	for i in _tab_buttons.size():
		_tab_buttons[i].button_pressed = i == int(_current_tab)


func _on_tab_pressed(index: int) -> void:
	_show_tab(index as Tab)


func _show_tab(tab: Tab) -> void:
	_current_tab = tab
	_cancel_controls_rebind()
	_controls_panel = null
	for i in _tab_buttons.size():
		_tab_buttons[i].button_pressed = i == int(tab)
	_building = true
	for child in content.get_children():
		child.queue_free()
	match tab:
		Tab.GRAPHICS:
			_build_graphics()
		Tab.AUDIO:
			_build_audio()
		Tab.GAMEPLAY:
			_build_gameplay()
		Tab.CONTROLS:
			_build_controls()
	_building = false


func _build_graphics() -> void:
	var panel := GraphicsSettingsPanelScene.instantiate()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(panel)
	if panel.has_method("refresh_from_settings"):
		panel.call("refresh_from_settings")


func _build_audio() -> void:
	var panel := AudioSettingsPanelScene.instantiate()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(panel)


func _build_gameplay() -> void:
	var panel := GameplaySettingsPanelScene.instantiate()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(panel)
	if panel.has_method("refresh_from_settings"):
		panel.call("refresh_from_settings")


func _build_controls() -> void:
	var panel_node := ControlsSettingsPanelScene.instantiate()
	panel_node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(panel_node)
	_controls_panel = panel_node
	if panel_node.has_signal("bindings_changed"):
		panel_node.bindings_changed.connect(func() -> void:
			_flash_status(tr("SETTINGS_BINDING_SAVED"))
		)
	if panel_node.has_method("refresh_from_settings"):
		panel_node.call("refresh_from_settings")


func _is_controls_rebinding() -> bool:
	return _controls_panel != null and is_instance_valid(_controls_panel) and _controls_panel.has_method("is_rebinding") and bool(_controls_panel.call("is_rebinding"))


func _cancel_controls_rebind() -> void:
	if _controls_panel != null and is_instance_valid(_controls_panel) and _controls_panel.has_method("cancel_rebind"):
		_controls_panel.call("cancel_rebind")


func _section(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", UiStyle.gold_color())
	label.add_theme_font_size_override("font_size", 16)
	content.add_child(label)


func _add_toggle(label_text: String, value: bool, setter: Callable) -> void:
	var row := _make_row(label_text)
	var check := CheckButton.new()
	check.button_pressed = value
	check.focus_mode = Control.FOCUS_ALL
	check.toggled.connect(func(v: bool) -> void:
		if _building:
			return
		setter.call(v)
		_flash_status(tr("SETTINGS_SAVED"))
	)
	row.add_child(check)
	content.add_child(row)


func _add_slider(
	label_text: String,
	min_v: float,
	max_v: float,
	step: float,
	value: float,
	format: String,
	setter: Callable
) -> void:
	var title := Label.new()
	title.text = label_text
	title.add_theme_color_override("font_color", UiStyle.body_color())
	content.add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var slider := HSlider.new()
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step
	slider.value = value
	slider.focus_mode = Control.FOCUS_ALL
	var value_label := Label.new()
	value_label.custom_minimum_size = Vector2(56, 0)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.add_theme_color_override("font_color", UiStyle.muted_color())
	value_label.text = format % int(round(value))
	slider.value_changed.connect(func(v: float) -> void:
		value_label.text = format % int(round(v))
		if _building:
			return
		setter.call(v)
		_flash_status(tr("SETTINGS_SAVED"))
	)
	row.add_child(slider)
	row.add_child(value_label)
	content.add_child(row)


func _add_option(label_text: String, options: PackedStringArray, index: int, setter: Callable) -> void:
	var row := _make_row(label_text)
	var option := OptionButton.new()
	option.focus_mode = Control.FOCUS_ALL
	option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for text in options:
		option.add_item(text)
	option.select(clampi(index, 0, options.size() - 1))
	option.item_selected.connect(func(i: int) -> void:
		if _building:
			return
		setter.call(i)
		_flash_status(tr("SETTINGS_SAVED"))
	)
	row.add_child(option)
	content.add_child(row)


func _make_row(label_text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(180, 0)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_color_override("font_color", UiStyle.body_color())
	row.add_child(label)
	return row


func _flash_status(text: String) -> void:
	status_label.text = text
	var tween := create_tween()
	status_label.modulate.a = 1.0
	tween.tween_interval(1.1)
	tween.tween_property(status_label, "modulate:a", 0.35, 0.4)


func _on_settings_changed(section: StringName) -> void:
	if section != &"general" and section != &"all":
		return
	if not visible or _building:
		return
	_apply_chrome_text()
	for i in mini(_tab_buttons.size(), TAB_KEYS.size()):
		_tab_buttons[i].text = tr(TAB_KEYS[i])
	_flash_status(tr("GAME_LANGUAGE_SAVED"))


func _style() -> void:
	UiStyle.apply_panel(panel)
	title_label.add_theme_color_override("font_color", UiStyle.title_color())
	title_label.add_theme_font_size_override("font_size", 26)
	status_label.add_theme_color_override("font_color", UiStyle.gold_color())
	status_label.add_theme_font_size_override("font_size", 12)
