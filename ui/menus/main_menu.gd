extends Control
## Fantasy main menu — presentation only; game flow unchanged.

const MenuButtonScene := preload("res://ui/common/menu_button.tscn")

@onready var atmosphere: ColorRect = %Atmosphere
@onready var safe_area: MarginContainer = %SafeArea
@onready var layout_box: HBoxContainer = %Layout
@onready var logo: Control = %GameLogo
@onready var menu_box: VBoxContainer = %MenuBox
@onready var version_label: Label = %VersionLabel
@onready var hint_label: Label = %HintLabel
@onready var settings_panel: Control = %SettingsPanel
@onready var credits_panel: Control = %CreditsPanel

var _new_game_button: Button
var _continue_button: Button
var _settings_button: Button
var _credits_button: Button
var _exit_button: Button
var _menu_buttons: Array[Button] = []
var _overlay_open: bool = false


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	UiStyle.apply_project_cursors()
	_build_menu_buttons()
	_wire_panels()
	_refresh_continue_state()
	_update_version()
	_apply_responsive_layout()
	get_viewport().size_changed.connect(_apply_responsive_layout)
	call_deferred("_focus_default")
	_play_menu_intro()
	if SettingsManager:
		SettingsManager.settings_changed.connect(_on_settings_changed)


func _build_menu_buttons() -> void:
	for child in menu_box.get_children():
		child.queue_free()
	_menu_buttons.clear()

	_new_game_button = _add_menu_button(tr("MENU_NEW_GAME"), _on_new_game_pressed)
	_continue_button = _add_menu_button(tr("MENU_CONTINUE"), _on_continue_pressed)
	_settings_button = _add_menu_button(tr("MENU_SETTINGS"), _on_settings_pressed)
	_credits_button = _add_menu_button(tr("MENU_CREDITS"), _on_credits_pressed)
	_exit_button = _add_menu_button(tr("MENU_EXIT"), _on_exit_pressed)

	_wire_focus_neighbors()
	hint_label.text = tr("MENU_HINT_CONTROLS")


func _add_menu_button(label: String, callback: Callable) -> Button:
	var button: Button = MenuButtonScene.instantiate() as Button
	button.text = label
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


func _wire_panels() -> void:
	if settings_panel.has_signal("closed"):
		settings_panel.closed.connect(_on_overlay_closed)
	if credits_panel.has_signal("closed"):
		credits_panel.closed.connect(_on_overlay_closed)


func _focus_default() -> void:
	if _overlay_open:
		return
	if _continue_button != null and not _continue_button.disabled:
		_continue_button.grab_focus()
	elif _new_game_button != null:
		_new_game_button.grab_focus()


func _refresh_continue_state() -> void:
	if _continue_button == null:
		return
	_continue_button.disabled = not SaveManager.has_save()


func _update_version() -> void:
	var version: String = str(ProjectSettings.get_setting("application/config/version", "0.0.0"))
	version_label.text = "v%s" % version


func _apply_responsive_layout() -> void:
	var viewport_size: Vector2 = get_viewport_rect().size
	var shortest: float = minf(viewport_size.x, viewport_size.y)
	var scale_factor: float = clampf(shortest / 720.0, 0.75, 1.35)
	var margin: int = int(round(clampf(viewport_size.x * 0.06, 28.0, 96.0)))
	safe_area.add_theme_constant_override("margin_left", margin)
	safe_area.add_theme_constant_override("margin_right", margin)
	safe_area.add_theme_constant_override("margin_top", int(round(margin * 0.85)))
	safe_area.add_theme_constant_override("margin_bottom", int(round(margin * 0.75)))
	if layout_box:
		layout_box.add_theme_constant_override(
			"separation",
			int(round(36.0 if viewport_size.x < 900.0 else 48.0))
		)
		layout_box.alignment = (
			BoxContainer.ALIGNMENT_CENTER if viewport_size.x < 800.0 else BoxContainer.ALIGNMENT_BEGIN
		)
	if logo and logo.has_method("apply_scale_factor"):
		logo.call("apply_scale_factor", scale_factor)
	var font_size: int = clampi(int(round(20.0 * scale_factor)), 16, 26)
	for button in _menu_buttons:
		if button.has_method("set_menu_font_size"):
			button.call("set_menu_font_size", font_size)
	version_label.add_theme_font_size_override("font_size", clampi(int(round(13.0 * scale_factor)), 11, 16))
	hint_label.add_theme_font_size_override("font_size", clampi(int(round(12.0 * scale_factor)), 10, 15))
	hint_label.visible = SettingsManager == null or SettingsManager.show_hud_hints
	menu_box.custom_minimum_size.x = clampf(280.0 * scale_factor, 220.0, 420.0)


func _play_menu_intro() -> void:
	menu_box.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(menu_box, "modulate:a", 1.0, 0.55).set_delay(0.15).set_trans(Tween.TRANS_CUBIC)


func _unhandled_input(event: InputEvent) -> void:
	if _overlay_open:
		return
	if event.is_action_pressed("ui_cancel"):
		# On root menu, cancel focuses Exit for confirmation via activate.
		if _exit_button:
			_exit_button.grab_focus()
		get_viewport().set_input_as_handled()


## --- Same game flow as before (unchanged logic) ---

func _on_new_game_pressed() -> void:
	if _overlay_open:
		return
	SaveManager.create_new_save()
	GameManager.start_new_game()


func _on_continue_pressed() -> void:
	if _overlay_open:
		return
	if not SaveManager.load_game():
		_refresh_continue_state()
		return
	GameManager.current_state = GameManager.GameState.PLAYING
	LoadingManager.load_game_world(GameManager.current_area_id)


func _on_settings_pressed() -> void:
	_overlay_open = true
	if settings_panel.has_method("open"):
		settings_panel.call("open")


func _on_credits_pressed() -> void:
	_overlay_open = true
	if credits_panel.has_method("open"):
		credits_panel.call("open")


func _on_exit_pressed() -> void:
	if _overlay_open:
		return
	get_tree().quit()


func _on_overlay_closed() -> void:
	_overlay_open = false
	_focus_default()


func _on_settings_changed(section: StringName) -> void:
	if section != &"general" and section != &"all":
		return
	_build_menu_buttons()
	_refresh_continue_state()
	_apply_responsive_layout()
	if not _overlay_open:
		_focus_default()
