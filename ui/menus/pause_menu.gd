extends CanvasLayer
## Pause overlay with resume and save actions.

@onready var resume_button: Button = %ResumeButton
@onready var save_button: Button = %SaveButton
@onready var quit_button: Button = %QuitToMenuButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	visible = false
	resume_button.pressed.connect(_on_resume_pressed)
	save_button.pressed.connect(_on_save_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	EventBus.game_paused.connect(_on_paused)
	EventBus.game_resumed.connect(_on_resumed)


func _on_paused() -> void:
	visible = true


func _on_resumed() -> void:
	visible = false


func _on_resume_pressed() -> void:
	GameManager.resume_game()


func _on_save_pressed() -> void:
	if SaveManager.save_game():
		save_button.text = "Saved!"
		await get_tree().create_timer(0.8, true, false, true).timeout
		if is_instance_valid(save_button):
			save_button.text = "Save"


func _on_quit_pressed() -> void:
	GameManager.return_to_main_menu()
