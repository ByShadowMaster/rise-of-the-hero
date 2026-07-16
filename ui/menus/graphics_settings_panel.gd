extends VBoxContainer
## Graphics settings with live apply, revert-to-open-state, and persistence.

signal graphics_changed

const FPS_OPTIONS: Array[int] = [0, 30, 60, 120, 144]

var _snapshot: Dictionary = {}
var _building: bool = false
var _window_option: OptionButton
var _resolution_option: OptionButton
var _vsync_check: CheckButton
var _aa_option: OptionButton
var _shadow_option: OptionButton
var _view_option: OptionButton
var _post_check: CheckButton
var _fps_option: OptionButton
var _scale_slider: HSlider
var _scale_label: Label
var _status: Label


func _ready() -> void:
	add_theme_constant_override("separation", 12)
	_capture_snapshot()
	_rebuild()
	if SettingsManager:
		SettingsManager.settings_changed.connect(_on_settings_changed)


func refresh_from_settings() -> void:
	_capture_snapshot()
	_rebuild()


func _capture_snapshot() -> void:
	if SettingsManager:
		_snapshot = SettingsManager.get_graphics_snapshot()


func _rebuild() -> void:
	_building = true
	for child in get_children():
		child.queue_free()

	var window_labels := PackedStringArray([tr("GFX_WINDOWED"), tr("GFX_BORDERLESS"), tr("GFX_FULLSCREEN")])
	var aa_labels := PackedStringArray([tr("GFX_OFF"), tr("GFX_AA_2X"), tr("GFX_AA_4X"), tr("GFX_AA_8X")])
	var shadow_labels := PackedStringArray([
		tr("GFX_OFF"), tr("GFX_LOW"), tr("GFX_MEDIUM"), tr("GFX_HIGH"), tr("GFX_ULTRA")
	])
	var view_labels := PackedStringArray([
		tr("GFX_NEAR"), tr("GFX_MEDIUM"), tr("GFX_FAR"), tr("GFX_ULTRA")
	])

	_add_header(tr("GFX_DISPLAY"))
	_window_option = _add_option_row(tr("GFX_WINDOW_MODE"), window_labels, SettingsManager.window_mode, _on_window_mode)
	var res_labels := PackedStringArray()
	for i in SettingsManager.RESOLUTION_PRESETS.size():
		res_labels.append(SettingsManager.resolution_label(i))
	_resolution_option = _add_option_row(tr("GFX_RESOLUTION"), res_labels, SettingsManager.resolution_index, _on_resolution)
	_vsync_check = _add_toggle_row(tr("GFX_VSYNC"), SettingsManager.vsync, _on_vsync)

	_add_header(tr("GFX_QUALITY"))
	_aa_option = _add_option_row(tr("GFX_AA"), aa_labels, SettingsManager.anti_aliasing, _on_aa)
	_shadow_option = _add_option_row(tr("GFX_SHADOWS"), shadow_labels, SettingsManager.shadow_quality, _on_shadow)
	_view_option = _add_option_row(tr("GFX_VIEW_DISTANCE"), view_labels, SettingsManager.view_distance, _on_view)
	_post_check = _add_toggle_row(tr("GFX_POST"), SettingsManager.post_processing, _on_post)

	_add_header(tr("GFX_PERFORMANCE"))
	var fps_labels := PackedStringArray()
	var fps_index := 0
	for i in FPS_OPTIONS.size():
		var fps: int = FPS_OPTIONS[i]
		fps_labels.append(tr("GFX_FPS_UNLIMITED") if fps == 0 else str(fps))
		if fps == SettingsManager.max_fps:
			fps_index = i
	_fps_option = _add_option_row(tr("GFX_MAX_FPS"), fps_labels, fps_index, _on_fps)
	_add_scale_row()

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	add_child(actions)
	var revert_btn := Button.new()
	revert_btn.text = tr("GFX_REVERT")
	revert_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	revert_btn.focus_mode = Control.FOCUS_ALL
	UiStyle.apply_button(revert_btn)
	revert_btn.pressed.connect(_on_revert)
	actions.add_child(revert_btn)
	var defaults_btn := Button.new()
	defaults_btn.text = tr("GFX_DEFAULTS")
	defaults_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	defaults_btn.focus_mode = Control.FOCUS_ALL
	UiStyle.apply_button(defaults_btn)
	defaults_btn.pressed.connect(_on_defaults)
	actions.add_child(defaults_btn)

	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.add_theme_color_override("font_color", UiStyle.gold_color())
	_status.add_theme_font_size_override("font_size", 12)
	_status.text = tr("GFX_STATUS")
	add_child(_status)

	_building = false
	_update_resolution_enabled()


func _add_header(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", UiStyle.gold_color())
	label.add_theme_font_size_override("font_size", 16)
	add_child(label)


func _add_option_row(label_text: String, items: PackedStringArray, index: int, callback: Callable) -> OptionButton:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	add_child(row)
	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(160, 0)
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
	return option


func _add_toggle_row(label_text: String, value: bool, callback: Callable) -> CheckButton:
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
	return check


func _add_scale_row() -> void:
	var title := Label.new()
	title.text = tr("GFX_RENDER_SCALE")
	title.add_theme_color_override("font_color", UiStyle.body_color())
	add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	add_child(row)
	_scale_slider = HSlider.new()
	_scale_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scale_slider.min_value = 50.0
	_scale_slider.max_value = 150.0
	_scale_slider.step = 5.0
	_scale_slider.value = SettingsManager.render_scale * 100.0
	_scale_slider.focus_mode = Control.FOCUS_ALL
	_scale_slider.value_changed.connect(_on_scale)
	row.add_child(_scale_slider)
	_scale_label = Label.new()
	_scale_label.custom_minimum_size = Vector2(48, 0)
	_scale_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_scale_label.add_theme_color_override("font_color", UiStyle.muted_color())
	_scale_label.text = "%d%%" % int(round(SettingsManager.render_scale * 100.0))
	row.add_child(_scale_label)


func _on_window_mode(index: int) -> void:
	if _building:
		return
	SettingsManager.set_window_mode(index)
	_update_resolution_enabled()
	_flash(tr("SETTINGS_APPLIED"))
	graphics_changed.emit()


func _on_resolution(index: int) -> void:
	if _building:
		return
	SettingsManager.set_resolution_index(index)
	_flash(tr("SETTINGS_APPLIED"))
	graphics_changed.emit()


func _on_vsync(value: bool) -> void:
	if _building:
		return
	SettingsManager.set_vsync(value)
	_flash(tr("SETTINGS_APPLIED"))
	graphics_changed.emit()


func _on_aa(index: int) -> void:
	if _building:
		return
	SettingsManager.set_anti_aliasing(index)
	_flash(tr("SETTINGS_APPLIED"))
	graphics_changed.emit()


func _on_shadow(index: int) -> void:
	if _building:
		return
	SettingsManager.set_shadow_quality(index)
	_flash(tr("SETTINGS_APPLIED"))
	graphics_changed.emit()


func _on_view(index: int) -> void:
	if _building:
		return
	SettingsManager.set_view_distance(index)
	_flash(tr("SETTINGS_APPLIED"))
	graphics_changed.emit()


func _on_post(value: bool) -> void:
	if _building:
		return
	SettingsManager.set_post_processing(value)
	_flash(tr("SETTINGS_APPLIED"))
	graphics_changed.emit()


func _on_fps(index: int) -> void:
	if _building:
		return
	SettingsManager.set_max_fps(FPS_OPTIONS[clampi(index, 0, FPS_OPTIONS.size() - 1)])
	_flash(tr("SETTINGS_APPLIED"))
	graphics_changed.emit()


func _on_scale(value: float) -> void:
	_scale_label.text = "%d%%" % int(round(value))
	if _building:
		return
	SettingsManager.set_render_scale(value / 100.0)
	_flash(tr("SETTINGS_APPLIED"))
	graphics_changed.emit()


func _on_revert() -> void:
	if _snapshot.is_empty():
		_flash(tr("GFX_NOTHING_REVERT"))
		return
	SettingsManager.apply_graphics_snapshot(_snapshot, true)
	_rebuild()
	_flash(tr("GFX_REVERTED"))
	graphics_changed.emit()


func _on_defaults() -> void:
	SettingsManager.reset_graphics_defaults()
	_capture_snapshot()
	_rebuild()
	_flash(tr("GFX_DEFAULTS_DONE"))
	graphics_changed.emit()


func _update_resolution_enabled() -> void:
	if _resolution_option:
		_resolution_option.disabled = SettingsManager.window_mode != SettingsManager.WindowModeSetting.WINDOWED


func _flash(text: String) -> void:
	if _status:
		_status.text = text


func _on_settings_changed(section: StringName) -> void:
	if section == &"general" or section == &"all":
		if not _building and is_inside_tree():
			_rebuild()
		return
	if section != &"graphics":
		return
	if _building:
		return
	# External change — refresh controls without resetting revert snapshot.
	_building = true
	if _window_option:
		_window_option.select(SettingsManager.window_mode)
	if _resolution_option:
		_resolution_option.select(SettingsManager.resolution_index)
	if _vsync_check:
		_vsync_check.button_pressed = SettingsManager.vsync
	if _aa_option:
		_aa_option.select(SettingsManager.anti_aliasing)
	if _shadow_option:
		_shadow_option.select(SettingsManager.shadow_quality)
	if _view_option:
		_view_option.select(SettingsManager.view_distance)
	if _post_check:
		_post_check.button_pressed = SettingsManager.post_processing
	_update_resolution_enabled()
	_building = false
