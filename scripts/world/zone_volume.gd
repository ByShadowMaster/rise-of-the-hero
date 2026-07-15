class_name ZoneVolume
extends Area3D
## Detects player entry into a named exploration zone.

@export var zone_id: StringName = &""
@export var zone_display_name: String = ""
@export var zone_size: Vector3 = Vector3(40, 12, 40)


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	monitorable = false
	var shape_node := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if shape_node != null:
		var box := BoxShape3D.new()
		box.size = zone_size
		shape_node.shape = box
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	if zone_id == &"demon_castle" and not GameManager.can_enter_demon_castle():
		EventBus.notice.emit(
			"◆ The Demon Castle rejects you — gather all four Key Fragments (%d/%d)." % [
				GameManager.collected_key_fragments,
				GameManager.KEY_FRAGMENTS_REQUIRED,
			]
		)
		return
	GameManager.current_area_id = zone_id
	EventBus.area_entered.emit(zone_id)
