extends Node
## Visual-only FP sword: Kenney blade + KayKit sword fallback.


const TOWN_BLADE := "res://assets/kenney_fantasy-town-kit/Models/GLB format/blade.glb"
const MINI_SWORD := "res://assets/kenney_mini-dungeon/Models/GLB format/weapon-sword.glb"
const KAY_SWORD := "res://assets/kaykit_adventurers/addons/kaykit_character_pack_adventures/Assets/gltf/sword_1handed.gltf"


func _ready() -> void:
	var host := get_parent()
	if host == null:
		return
	for child_name in ["Blade", "Guard", "Hilt"]:
		var n := host.get_node_or_null(child_name)
		if n is GeometryInstance3D:
			(n as GeometryInstance3D).visible = false
	var path := TOWN_BLADE
	if not ResourceLoader.exists(path):
		path = MINI_SWORD if ResourceLoader.exists(MINI_SWORD) else KAY_SWORD
	VisualModel.attach(
		host,
		path,
		Vector3(0.0, 0.15, 0.0),
		90.0,
		Vector3(0.55, 0.55, 0.55),
		PackedStringArray([])
	)
