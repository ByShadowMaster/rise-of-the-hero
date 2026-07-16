extends VBoxContainer
## Reusable audio volume panel with live preview. Persists via SettingsManager.

signal volumes_changed

const ROWS := [
	{"id": &"master", "label_key": "AUDIO_MASTER", "getter": "master_volume", "setter": "set_master_volume"},
	{"id": &"music", "label_key": "AUDIO_MUSIC", "getter": "music_volume", "setter": "set_music_volume"},
	{"id": &"sfx", "label_key": "AUDIO_SFX", "getter": "sfx_volume", "setter": "set_sfx_volume"},
	{"id": &"ambient", "label_key": "AUDIO_AMBIENT", "getter": "ambient_volume", "setter": "set_ambient_volume"},
	{"id": &"ui", "label_key": "AUDIO_UI", "getter": "ui_volume", "setter": "set_ui_volume"},
]

var _sliders: Dictionary = {}
var _value_labels: Dictionary = {}
var _building: bool = false
var _preview_cooldown: float = 0.0


func _ready() -> void:
	add_theme_constant_override("separation", 14)
	_rebuild()
	set_process(true)
	if SettingsManager:
		SettingsManager.settings_changed.connect(_on_settings_changed)


func _process(delta: float) -> void:
	if _preview_cooldown > 0.0:
		_preview_cooldown = maxf(0.0, _preview_cooldown - delta)


func refresh_from_settings() -> void:
	_rebuild()


func _rebuild() -> void:
	_building = true
	for child in get_children():
		child.queue_free()
	_sliders.clear()
	_value_labels.clear()

	var header := Label.new()
	header.text = tr("AUDIO_HEADER")
	header.add_theme_color_override("font_color", UiStyle.gold_color())
	header.add_theme_font_size_override("font_size", 16)
	add_child(header)

	var hint := Label.new()
	hint.text = tr("AUDIO_HINT")
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_color_override("font_color", UiStyle.muted_color())
	hint.add_theme_font_size_override("font_size", 12)
	add_child(hint)

	for row in ROWS:
		_add_volume_row(row)

	_building = false


func _add_volume_row(row: Dictionary) -> void:
	var id: StringName = row["id"]
	var title := Label.new()
	title.text = tr(String(row["label_key"]))
	title.add_theme_color_override("font_color", UiStyle.body_color())
	add_child(title)

	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	add_child(line)

	var slider := HSlider.new()
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 1.0
	slider.focus_mode = Control.FOCUS_ALL
	var current: float = float(SettingsManager.get(row["getter"])) * 100.0
	slider.value = current
	line.add_child(slider)

	var value := Label.new()
	value.custom_minimum_size = Vector2(48, 0)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.add_theme_color_override("font_color", UiStyle.muted_color())
	value.text = "%d%%" % int(round(current))
	line.add_child(value)

	var preview_btn := Button.new()
	preview_btn.text = tr("AUDIO_PREVIEW")
	preview_btn.focus_mode = Control.FOCUS_ALL
	preview_btn.custom_minimum_size = Vector2(88, 0)
	UiStyle.apply_button(preview_btn)
	preview_btn.pressed.connect(_preview.bind(id))
	line.add_child(preview_btn)

	slider.value_changed.connect(_on_slider_changed.bind(id, row["setter"], value))
	_sliders[id] = slider
	_value_labels[id] = value


func _on_slider_changed(value: float, id: StringName, setter_name: String, value_label: Label) -> void:
	value_label.text = "%d%%" % int(round(value))
	if _building:
		return
	SettingsManager.call(setter_name, value / 100.0)
	volumes_changed.emit()
	_preview(id)


func _preview(category: StringName) -> void:
	if _preview_cooldown > 0.0:
		return
	_preview_cooldown = 0.12
	if AudioManager and AudioManager.has_method("preview_audio_category"):
		AudioManager.preview_audio_category(category)


func _on_settings_changed(section: StringName) -> void:
	if section == &"general" or section == &"all":
		if not _building and is_inside_tree():
			_rebuild()
		return
	if section != &"audio":
		return
	if _building or not is_inside_tree():
		return
	# Sync slider positions if changed elsewhere.
	for row in ROWS:
		var id: StringName = row["id"]
		if not _sliders.has(id):
			continue
		var slider: HSlider = _sliders[id]
		var label: Label = _value_labels[id]
		var current: float = float(SettingsManager.get(row["getter"])) * 100.0
		if absf(slider.value - current) > 0.5:
			_building = true
			slider.value = current
			label.text = "%d%%" % int(round(current))
			_building = false
