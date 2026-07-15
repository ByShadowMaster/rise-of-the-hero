class_name AreaTrigger
extends Area3D
## Emits area entry events and optional scene travel.

@export var area_id: StringName = &""
@export var travel_scene_path: String = ""
@export var auto_travel: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	EventBus.area_entered.emit(area_id)
	if auto_travel and not travel_scene_path.is_empty():
		GameManager.change_area(area_id, travel_scene_path)
