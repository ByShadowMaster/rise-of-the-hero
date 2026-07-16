extends CanvasLayer
## Pause menu — matches main-menu visual language; uses SaveManager + Settings.

const MenuButtonScene := preload("res://ui/common/menu_button.tscn")
const SettingsPanelScene := preload("res://ui/menus/settings_panel.tscn")

@onready var root: Control = %Root
@onready var panel: PanelContainer = %Panel
@onready var title_label: Label = %TitleLabel
@onready var hint_label: Label = %HintLabel
@onready var menu_box: VBoxContainer = %MenuBox
@onready var status_label: Label = %StatusLabel

var _resume_button: Button
var _save_button: Button
var _load_button: Button
var _settings_button: Button
var _main_menu_button: Button
var _exit_button: Button
var _menu_buttons: Array[Button] = []
var _settings_panel: Control
var _overlay_open: bool = false
var _status_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	visible = false
	layer = 64
	_style_panel()
	_build_menu_buttons()
	_ensure_settings_panel()
	EventBus.game_paused.connect(_on_paused)
	EventBus.game_resumed.connect(_on_resumed)
	if SettingsManager:
		SettingsManager.settings_changed.connect(_on_settings_changed)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if _overlay_open:
		return
	if event.is_action_pressed("ui_cancel"):
		_on_resume_pressed()
		get_viewport().set_input_as_handled()


func _on_paused() -> void:
	visible = true
	_overlay_open = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh_localized_chrome()
	_refresh_load_state()
	_set_status("")
	_play_open_anim()
	call_deferred("_focus_default")


func _on_resumed() -> void:
	_overlay_open = false
	if _settings_panel and _settings_panel.visible and _settings_panel.has_method("close"):
		_settings_panel.call("close")
	visible = false


func _build_menu_buttons() -> void:
	for child in menu_box.get_children():
		child.queue_free()
	_menu_buttons.clear()
	_resume_button = _add_button(tr("PAUSE_RESUME"), _on_resume_pressed)
	_save_button = _add_button(tr("PAUSE_SAVE"), _on_save_pressed)
	_load_button = _add_button(tr("PAUSE_LOAD"), _on_load_pressed)
	_settings_button = _add_button(tr("PAUSE_SETTINGS"), _on_settings_pressed)
	_main_menu_button = _add_button(tr("PAUSE_MAIN_MENU"), _on_main_menu_pressed)
	_exit_button = _add_button(tr("PAUSE_EXIT"), _on_exit_pressed)
	_wire_focus_neighbors()
	_refresh_load_state()


func _refresh_localized_chrome() -> void:
	title_label.text = tr("PAUSE_TITLE")
	hint_label.text = tr("PAUSE_HINT")
	hint_label.visible = SettingsManager == null or SettingsManager.show_hud_hints
	_build_menu_buttons()


func _add_button(label: String, callback: Callable) -> Button:
	var button: Button = MenuButtonScene.instantiate() as Button
	button.text = label
	button.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_box.add_child(button)
	button.pressed.connect(callback)
	_menu_buttons.append(button)
	return button


func _wire_focus_neighbors() -> void:
	var count: int = _menu_buttons.size()
	for i in count:
		var button := _menu_buttons[i]
		var prev_i: int = (i - 1 + count) % count
		var next_i: int = (i + 1) % count
		button.focus_neighbor_top = button.get_path_to(_menu_buttons[prev_i])
		button.focus_neighbor_bottom = button.get_path_to(_menu_buttons[next_i])
		button.focus_neighbor_left = button.focus_neighbor_top
		button.focus_neighbor_right = button.focus_neighbor_bottom
		button.focus_previous = button.focus_neighbor_top
		button.focus_next = button.focus_neighbor_bottom


func _focus_default() -> void:
	if not visible or _overlay_open:
		return
	if _resume_button:
		_resume_button.grab_focus()


func _refresh_load_state() -> void:
	if _load_button == null:
		return
	_load_button.disabled = not SaveManager.has_save()


func _ensure_settings_panel() -> void:
	_settings_panel = SettingsPanelScene.instantiate()
	_settings_panel.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	root.add_child(_settings_panel)
	if _settings_panel.has_signal("closed"):
		_settings_panel.closed.connect(_on_settings_closed)


func _style_panel() -> void:
	UiStyle.apply_panel(panel)
	title_label.add_theme_color_override("font_color", UiStyle.title_color())
	title_label.add_theme_font_size_override("font_size", 28)
	hint_label.add_theme_color_override("font_color", UiStyle.muted_color())
	hint_label.add_theme_font_size_override("font_size", 12)
	hint_label.visible = SettingsManager == null or SettingsManager.show_hud_hints
	status_label.add_theme_color_override("font_color", UiStyle.gold_color())
	status_label.add_theme_font_size_override("font_size", 13)


func _play_open_anim() -> void:
	root.modulate.a = 0.0
	panel.scale = Vector2(0.96, 0.96)
	panel.pivot_offset = panel.size * 0.5
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(root, "modulate:a", 1.0, 0.18)
	tween.tween_property(panel, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _set_status(text: String, clear_after: float = 0.0) -> void:
	status_label.text = text
	if _status_tween != null:
		_status_tween.kill()
	if clear_after <= 0.0 or text.is_empty():
		return
	_status_tween = create_tween()
	_status_tween.tween_interval(clear_after)
	_status_tween.tween_callback(func() -> void:
		if is_instance_valid(status_label):
			status_label.text = ""
	)


func _on_resume_pressed() -> void:
	if _overlay_open:
		return
	GameManager.resume_game()


func _on_save_pressed() -> void:
	if _overlay_open:
		return
	if SaveManager.save_game():
		_set_status(tr("PAUSE_SAVED"), 1.4)
		if _save_button:
			var previous: String = _save_button.text
			_save_button.text = tr("PAUSE_SAVED_BTN")
			await get_tree().create_timer(0.85, true, false, true).timeout
			if is_instance_valid(_save_button):
				_save_button.text = previous
		_refresh_load_state()
	else:
		_set_status(tr("PAUSE_SAVE_FAILED"), 1.6)


func _on_load_pressed() -> void:
	if _overlay_open:
		return
	if not SaveManager.has_save():
		_refresh_load_state()
		_set_status(tr("PAUSE_NO_SAVE"), 1.4)
		return
	if not SaveManager.load_game():
		_set_status(tr("PAUSE_LOAD_FAILED"), 1.6)
		_refresh_load_state()
		return
	get_tree().paused = false
	GameManager.current_state = GameManager.GameState.PLAYING
	visible = false
	LoadingManager.load_game_world(GameManager.current_area_id)


func _on_settings_pressed() -> void:
	_overlay_open = true
	if _settings_panel and _settings_panel.has_method("open"):
		_settings_panel.call("open")


func _on_settings_closed() -> void:
	_overlay_open = false
	_focus_default()


func _on_main_menu_pressed() -> void:
	if _overlay_open:
		return
	get_tree().paused = false
	GameManager.return_to_main_menu()


func _on_exit_pressed() -> void:
	if _overlay_open:
		return
	get_tree().quit()


func _on_settings_changed(section: StringName) -> void:
	if section != &"general" and section != &"all":
		return
	if not visible:
		return
	_refresh_localized_chrome()
	if not _overlay_open:
		_focus_default()
