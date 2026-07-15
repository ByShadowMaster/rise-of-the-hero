extends Control
## Main menu entry point.

@onready var new_game_button: Button = %NewGameButton
@onready var continue_button: Button = %ContinueButton
@onready var quit_button: Button = %QuitButton


func _ready() -> void:
	new_game_button.pressed.connect(_on_new_game_pressed)
	continue_button.pressed.connect(_on_continue_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	continue_button.disabled = not SaveManager.has_save()


func _on_new_game_pressed() -> void:
	SaveManager.create_new_save()
	GameManager.start_new_game()


func _on_continue_pressed() -> void:
	if not SaveManager.load_game():
		continue_button.disabled = true
		return
	GameManager.current_state = GameManager.GameState.PLAYING
	get_tree().change_scene_to_file(GameManager.GAME_SCENE)


func _on_quit_pressed() -> void:
	get_tree().quit()
