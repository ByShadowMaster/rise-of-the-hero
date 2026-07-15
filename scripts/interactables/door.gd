class_name Door
extends Node3D
## Simple door that can require a key or unlocked area.

@export var door_id: StringName = &""
@export var required_item_id: StringName = &""
@export var leads_to_area: StringName = &""
@export var leads_to_scene: String = ""
@export var is_locked: bool = false

@onready var interactable: InteractableComponent = $InteractableComponent


func _ready() -> void:
	interactable.prompt_text = "Enter" if not is_locked else "Unlock"
	interactable.interacted.connect(_on_interacted)


func _on_interacted(_actor: Node) -> void:
	if is_locked:
		if required_item_id != &"" and InventoryManager.has_item(required_item_id):
			is_locked = false
			interactable.prompt_text = "Enter"
		else:
			return
	if leads_to_scene.is_empty():
		return
	GameManager.change_area(leads_to_area, leads_to_scene)
