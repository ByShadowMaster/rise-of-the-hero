extends Node
## Root controller for playable scenes.

@onready var world: Node3D = $World
@onready var ui: CanvasLayer = $UI


func _ready() -> void:
	GameManager.current_state = GameManager.GameState.PLAYING
	UiStyle.apply_project_cursors()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if GameManager.current_state == GameManager.GameState.GAME_OVER:
		return
	if event.is_action_pressed("pause"):
		GameManager.toggle_pause()
		Input.mouse_mode = (
			Input.MOUSE_MODE_VISIBLE
			if GameManager.current_state == GameManager.GameState.PAUSED
			else Input.MOUSE_MODE_CAPTURED
		)
