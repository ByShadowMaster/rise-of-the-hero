extends Node
## Visual-only: attaches creature mesh for slime / wolf / generic enemies.

const PETS := "res://assets/kenney_cube-pets/Models/GLB format/"
const GRAVE := "res://assets/kenney_graveyard-kit/Models/GLB format/"
const MINI_DUNGEON := "res://assets/kenney_mini-dungeon/Models/GLB format/"
const KAY := "res://assets/kaykit_adventurers/addons/kaykit_character_pack_adventures/Characters/gltf/"


func _ready() -> void:
	var host := get_parent()
	if host == null:
		return
	var enemy_id := ""
	if "enemy_data" in host and host.get("enemy_data") != null:
		enemy_id = String(host.enemy_data.id)
	# Hide procedural placeholder assemblies (e.g. Forest Guardian Model).
	var model := host.get_node_or_null("Model")
	if model is Node3D:
		(model as Node3D).visible = false
	var entry := _entry_for(enemy_id)
	VisualModel.hide_placeholder_meshes(host, PackedStringArray(["MeshInstance3D"]))
	VisualModel.attach(
		host,
		String(entry["path"]),
		Vector3(0.0, float(entry.get("y", 0.0)), 0.0),
		float(entry.get("yaw", 180.0)),
		entry.get("scale", Vector3.ONE) as Vector3,
		PackedStringArray([])
	)


func _entry_for(enemy_id: String) -> Dictionary:
	match enemy_id:
		"slime":
			return {"path": PETS + "animal-caterpillar.glb", "scale": Vector3(2.2, 2.2, 2.2), "y": 0.15}
		"wolf":
			return {"path": PETS + "animal-fox.glb", "scale": Vector3(2.4, 2.4, 2.4), "y": 0.05}
		"forest_guardian":
			return {"path": "res://assets/kenney_mini-forest/Models/GLB format/tree-high.glb", "scale": Vector3(2.8, 2.4, 2.8), "y": 0.0}
		"spider_queen":
			return {"path": PETS + "animal-crab.glb", "scale": Vector3(3.2, 3.2, 3.2), "y": 0.2}
		"ancient_knight":
			return {"path": KAY + "Knight.glb", "scale": Vector3(1.6, 1.6, 1.6), "y": 0.0}
		"demon_general":
			return {"path": MINI_DUNGEON + "character-orc.glb", "scale": Vector3(2.2, 2.2, 2.2), "y": 0.0}
		"demon_king":
			return {"path": GRAVE + "character-vampire.glb", "scale": Vector3(2.6, 2.6, 2.6), "y": 0.0}
		_:
			if enemy_id.contains("demon") or enemy_id.contains("corrupt"):
				return {"path": GRAVE + "character-zombie.glb", "scale": Vector3(1.8, 1.8, 1.8)}
			if enemy_id.contains("skeleton") or enemy_id.contains("ruin"):
				return {"path": GRAVE + "character-skeleton.glb", "scale": Vector3(1.8, 1.8, 1.8)}
			return {"path": PETS + "animal-hog.glb", "scale": Vector3(2.0, 2.0, 2.0), "y": 0.05}
