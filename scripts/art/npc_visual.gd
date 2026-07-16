extends Node
## Visual-only: swaps placeholder capsule for a Kenney/KayKit character mesh.

const BLOCKY := "res://assets/kenney_blocky-characters/Models/GLB format/"
const GRAVE := "res://assets/kenney_graveyard-kit/Models/GLB format/"
const FOREST := "res://assets/kenney_mini-forest/Models/GLB format/"
const MINI_DUNGEON := "res://assets/kenney_mini-dungeon/Models/GLB format/"
const KAY := "res://assets/kaykit_adventurers/addons/kaykit_character_pack_adventures/Characters/gltf/"


func _ready() -> void:
	var host := get_parent()
	if host == null:
		return
	var npc_id := ""
	if "npc_id" in host:
		npc_id = String(host.get("npc_id"))
	var entry: Dictionary = _entry_for(npc_id)
	VisualModel.attach(
		host,
		String(entry.get("path", BLOCKY + "character-a.glb")),
		Vector3(0.0, float(entry.get("y", 0.0)), 0.0),
		float(entry.get("yaw", 180.0)),
		entry.get("scale", Vector3(1.35, 1.35, 1.35)) as Vector3,
		PackedStringArray(["MeshInstance3D"])
	)


func _entry_for(npc_id: String) -> Dictionary:
	match npc_id:
		"village_elder":
			return {"path": GRAVE + "character-keeper.glb", "scale": Vector3(1.5, 1.5, 1.5), "y": 0.0}
		"merchant":
			return {"path": BLOCKY + "character-c.glb", "scale": Vector3(1.4, 1.4, 1.4)}
		"blacksmith":
			return {"path": KAY + "Barbarian.glb", "scale": Vector3(1.15, 1.15, 1.15)}
		"healer":
			return {"path": GRAVE + "character-ghost.glb", "scale": Vector3(1.45, 1.45, 1.45)}
		"alchemist":
			return {"path": KAY + "Mage.glb", "scale": Vector3(1.15, 1.15, 1.15)}
		"guard_captain":
			return {"path": KAY + "Knight.glb", "scale": Vector3(1.2, 1.2, 1.2)}
		"farmer":
			return {"path": BLOCKY + "character-e.glb", "scale": Vector3(1.35, 1.35, 1.35)}
		"hunter":
			return {"path": FOREST + "character-archer.glb", "scale": Vector3(1.45, 1.45, 1.45)}
		"scholar":
			return {"path": BLOCKY + "character-g.glb", "scale": Vector3(1.35, 1.35, 1.35)}
		"seer":
			return {"path": GRAVE + "character-vampire.glb", "scale": Vector3(1.45, 1.45, 1.45)}
		_:
			return {"path": BLOCKY + "character-a.glb", "scale": Vector3(1.35, 1.35, 1.35)}
