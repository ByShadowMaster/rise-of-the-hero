class_name InteractableComponent
extends Area3D
## Detects the player and exposes an interact action.

signal interacted(actor: Node)
signal focused
signal unfocused

@export var prompt_text: String = "Interact"
@export var is_enabled: bool = true

var _is_focused: bool = false


func _ready() -> void:
	add_to_group("interactable")
	monitoring = true
	monitorable = false
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func interact(actor: Node) -> void:
	if not is_enabled:
		return
	interacted.emit(actor)


func set_enabled(enabled: bool) -> void:
	is_enabled = enabled
	if not enabled and _is_focused:
		_is_focused = false
		unfocused.emit()
		EventBus.interaction_cleared.emit()


func _on_body_entered(body: Node3D) -> void:
	if not is_enabled:
		return
	if body.is_in_group("player"):
		_is_focused = true
		focused.emit()
		EventBus.interaction_available.emit(prompt_text)


func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("player") and _is_focused:
		_is_focused = false
		unfocused.emit()
		EventBus.interaction_cleared.emit()
