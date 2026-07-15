extends CanvasLayer
## Death overlay: lose 10% gold, respawn in village, keep playing.

@onready var root: Control = %Root
@onready var panel: PanelContainer = %Panel
@onready var title_label: Label = %TitleLabel
@onready var detail_label: Label = %DetailLabel
@onready var continue_button: Button = %ContinueButton

var _pending_gold_loss: int = 0
var _is_open: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 55
	_set_visible(false)
	UiStyle.apply_panel(panel)
	UiStyle.apply_button(continue_button)
	title_label.add_theme_color_override("font_color", Color(0.92, 0.35, 0.3, 1.0))
	detail_label.add_theme_color_override("font_color", UiStyle.body_color())
	continue_button.pressed.connect(_on_continue_pressed)
	EventBus.player_died.connect(_on_player_died)


func _unhandled_input(event: InputEvent) -> void:
	if not _is_open:
		return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("interact"):
		_on_continue_pressed()
		get_viewport().set_input_as_handled()


func _on_player_died() -> void:
	_pending_gold_loss = int(floor(float(InventoryManager.gold) * 0.1))
	title_label.text = "You Died"
	if _pending_gold_loss > 0:
		detail_label.text = (
			"You collapse in battle.\n\nInventory kept.\nGold lost: %d (10%%)\nRespawn with 50%% HP in the village."
			% _pending_gold_loss
		)
	else:
		detail_label.text = (
			"You collapse in battle.\n\nInventory kept.\nNo gold to lose.\nRespawn with 50%% HP in the village."
		)
	_set_visible(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_continue_pressed() -> void:
	if not _is_open:
		return
	_set_visible(false)
	GameManager.respawn_in_village()


func _set_visible(value: bool) -> void:
	_is_open = value
	root.visible = value
