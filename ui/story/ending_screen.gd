extends CanvasLayer
## Non-blocking until shown; closing returns to the main menu.


@onready var panel: Control = %Panel
@onready var title_label: Label = %TitleLabel
@onready var body_label: Label = %BodyLabel
@onready var continue_button: Button = %ContinueButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	if panel != null:
		panel.visible = false
	continue_button.pressed.connect(_on_continue)
	EventBus.story_ending_requested.connect(show_ending)
	UiStyle.apply_button(continue_button)


func show_ending() -> void:
	visible = true
	if panel != null:
		panel.visible = true
	GameManager.current_state = GameManager.GameState.CUTSCENE
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	WorldEventManager.set_enabled(false)
	title_label.text = "Rise of the Hero"
	body_label.text = "\n".join([
		"The Demon King's soul unravels into quiet light.",
		"Four Key Fragments cool in your pack — seals no longer needed,",
		"because the hunger that demanded them is gone.",
		"",
		"In the village, the Elder will keep a fire for you.",
		"Across the kingdoms, songs will begin with a name",
		"they do not yet know how to spell.",
		"",
		"Yours.",
		"",
		"The Abyss will remember this defeat.",
		"Let the world forget the century of fear.",
	])


func _on_continue() -> void:
	GameManager.return_to_main_menu()
