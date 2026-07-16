extends CanvasLayer
## Dark-fantasy death screen with fade, cause, gold loss, respawn, and main menu.

@onready var root: Control = %Root
@onready var fade: ColorRect = %Fade
@onready var dimmer: ColorRect = %Dimmer
@onready var panel: PanelContainer = %Panel
@onready var title_label: Label = %TitleLabel
@onready var cause_label: Label = %CauseLabel
@onready var gold_label: Label = %GoldLabel
@onready var hint_label: Label = %HintLabel
@onready var respawn_button: Button = %RespawnButton
@onready var main_menu_button: Button = %MainMenuButton

var _is_open: bool = false
var _pending_gold_loss: int = 0
var _busy: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 55
	root.visible = false
	fade.modulate.a = 0.0
	_style()
	respawn_button.pressed.connect(_on_respawn_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)
	EventBus.player_died.connect(_on_player_died)


func _style() -> void:
	UiStyle.apply_panel(panel)
	UiStyle.apply_button(respawn_button)
	UiStyle.apply_button(main_menu_button)
	title_label.add_theme_color_override("font_color", Color(0.78, 0.18, 0.16, 1.0))
	cause_label.add_theme_color_override("font_color", Color(0.88, 0.78, 0.68, 1.0))
	gold_label.add_theme_color_override("font_color", UiStyle.gold_color())
	hint_label.add_theme_color_override("font_color", UiStyle.muted_color())


func _unhandled_input(event: InputEvent) -> void:
	if not _is_open or _busy:
		return
	if event.is_action_pressed("ui_accept"):
		_on_respawn_pressed()
		get_viewport().set_input_as_handled()


func _on_player_died() -> void:
	_pending_gold_loss = GameManager.preview_death_gold_loss()
	title_label.text = tr("DEATH_TITLE")
	cause_label.text = _resolve_cause()
	if _pending_gold_loss > 0:
		gold_label.text = tr("DEATH_GOLD_LOST") % _pending_gold_loss
	else:
		gold_label.text = tr("DEATH_GOLD_NONE")
	hint_label.text = tr("DEATH_HINT")
	respawn_button.text = tr("DEATH_RESPAWN")
	main_menu_button.text = tr("DEATH_MAIN_MENU")
	_open_with_fade()


func _resolve_cause() -> String:
	var tree := get_tree()
	if tree == null:
		return tr("DEATH_FALLEN")
	var player := tree.get_first_node_in_group("player")
	if player != null and "last_death_cause" in player:
		var killer: String = String(player.last_death_cause).strip_edges()
		if not killer.is_empty():
			return tr("DEATH_SLAIN_BY") % killer
	return tr("DEATH_FALLEN")


func _open_with_fade() -> void:
	_is_open = true
	_busy = true
	root.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	fade.modulate.a = 0.0
	panel.modulate.a = 0.0
	dimmer.modulate.a = 0.0
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(fade, "modulate:a", 1.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_property(dimmer, "modulate:a", 1.0, 0.7).set_delay(0.15)
	tween.tween_property(panel, "modulate:a", 1.0, 0.45).set_delay(0.35)
	tween.chain().tween_callback(func() -> void:
		_busy = false
		if respawn_button:
			respawn_button.grab_focus()
	)


func _on_respawn_pressed() -> void:
	if not _is_open or _busy:
		return
	_busy = true
	var tween := create_tween()
	tween.tween_property(panel, "modulate:a", 0.0, 0.2)
	tween.parallel().tween_property(dimmer, "modulate:a", 0.0, 0.25)
	tween.tween_property(fade, "modulate:a", 1.0, 0.2)
	tween.tween_callback(func() -> void:
		GameManager.respawn_in_village()
		_close_after_action()
	)
	tween.tween_property(fade, "modulate:a", 0.0, 0.45)


func _on_main_menu_pressed() -> void:
	if not _is_open or _busy:
		return
	_busy = true
	var tween := create_tween()
	tween.tween_property(panel, "modulate:a", 0.0, 0.2)
	tween.parallel().tween_property(dimmer, "modulate:a", 0.0, 0.25)
	tween.tween_property(fade, "modulate:a", 1.0, 0.35)
	tween.tween_callback(func() -> void:
		_is_open = false
		root.visible = false
		_busy = false
		GameManager.return_to_main_menu()
	)


func _close_after_action() -> void:
	_is_open = false
	root.visible = false
	fade.modulate.a = 0.0
	_busy = false
