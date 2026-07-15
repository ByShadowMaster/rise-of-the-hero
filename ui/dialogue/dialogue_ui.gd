extends CanvasLayer
## Bottom dialogue banner (Control only).

@onready var root: Control = %Root
@onready var panel: PanelContainer = %Panel
@onready var speaker_label: Label = %SpeakerLabel
@onready var body_label: Label = %BodyLabel
@onready var continue_button: Button = %ContinueButton
@onready var close_button: Button = %CloseButton
@onready var choices: VBoxContainer = %Choices

var _npc: NpcBase = null
var _dialogue: DialogueData = null
var _actor: Node = null
var _index: int = 0
var _is_open: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_set_visible(false)
	UiStyle.apply_panel(panel)
	UiStyle.apply_button(continue_button)
	UiStyle.apply_button(close_button)
	speaker_label.add_theme_color_override("font_color", UiStyle.title_color())
	body_label.add_theme_color_override("font_color", UiStyle.body_color())
	continue_button.pressed.connect(_on_continue_pressed)
	close_button.pressed.connect(close)
	EventBus.dialogue_started.connect(_on_dialogue_started)


func _unhandled_input(event: InputEvent) -> void:
	if not _is_open:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		_on_continue_pressed()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _on_dialogue_started(npc: Node, dialogue: DialogueData) -> void:
	if npc is NpcBase:
		open(npc as NpcBase, dialogue)


func open(npc: NpcBase, dialogue: DialogueData) -> void:
	_npc = npc
	_dialogue = dialogue
	_actor = npc._current_actor
	_index = 0
	_is_open = true
	_set_visible(true)
	GameManager.current_state = GameManager.GameState.DIALOGUE
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_show_current_line()


func close() -> void:
	if not _is_open:
		return
	_is_open = false
	_set_visible(false)
	var npc_ref := _npc
	var actor_ref := _actor
	_npc = null
	_dialogue = null
	_actor = null
	_index = 0
	if GameManager.current_state == GameManager.GameState.DIALOGUE:
		GameManager.current_state = GameManager.GameState.PLAYING
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if npc_ref != null:
		npc_ref.on_dialogue_finished(actor_ref)


func _set_visible(value: bool) -> void:
	root.visible = value


func _show_current_line() -> void:
	if _dialogue == null:
		close()
		return
	speaker_label.text = _dialogue.speaker_name
	var line := _dialogue.get_line(_index)
	if line == null:
		close()
		return
	body_label.text = line.text
	var is_last := _index >= _dialogue.lines.size() - 1
	continue_button.text = "Done" if is_last else "Continue"
	for child in choices.get_children():
		child.queue_free()
	# Continuity choices for solo scope: Continue / Close only.
	if _npc != null:
		_npc.on_dialogue_line_action(line, _actor)


func _on_continue_pressed() -> void:
	if _dialogue == null:
		close()
		return
	if _index >= _dialogue.lines.size() - 1:
		close()
		return
	_index += 1
	_show_current_line()
