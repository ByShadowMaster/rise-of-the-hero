extends Node
## Visual-only pickups: coin / potion / quest relic meshes.


const COIN := "res://assets/kenney_platformer-kit/Models/GLB format/coin-gold.glb"
const HEART := "res://assets/kenney_platformer-kit/Models/GLB format/heart.glb"
const CHALICE := "res://assets/kenney_graveyard-kit/Models/GLB format/detail-chalice.glb"
const POT := "res://assets/kenney_nature-kit/Models/GLTF format/pot_small.glb"
const BLADE := "res://assets/kenney_mini-dungeon/Models/GLB format/weapon-sword.glb"
const URN := "res://assets/kenney_graveyard-kit/Models/GLB format/urn-round.glb"


@export_enum("auto", "gold", "potion", "quest", "weapon", "material", "generic") var kind: String = "auto"


func _ready() -> void:
	call_deferred("_attach")


func _attach() -> void:
	var host := get_parent()
	if host == null:
		return
	var resolved := kind
	if resolved == "auto":
		resolved = _infer_kind(host)
	var path := HEART if ResourceLoader.exists(HEART) else CHALICE
	var sc := Vector3(1.4, 1.4, 1.4)
	match resolved:
		"gold":
			path = COIN if ResourceLoader.exists(COIN) else CHALICE
			sc = Vector3(2.2, 2.2, 2.2)
		"potion":
			path = POT if ResourceLoader.exists(POT) else HEART
			sc = Vector3(1.6, 1.6, 1.6)
		"quest":
			path = CHALICE
			sc = Vector3(1.8, 1.8, 1.8)
		"weapon":
			path = BLADE
			sc = Vector3(1.2, 1.2, 1.2)
		"material":
			path = URN if ResourceLoader.exists(URN) else CHALICE
			sc = Vector3(1.5, 1.5, 1.5)
		_:
			pass
	VisualModel.attach(host, path, Vector3(0.0, 0.15, 0.0), 0.0, sc, PackedStringArray(["MeshInstance3D"]))


func _infer_kind(host: Node) -> String:
	var gold := int(host.get("gold_amount")) if "gold_amount" in host else 0
	var item = host.get("item") if "item" in host else null
	if gold > 0 and item == null:
		return "gold"
	if item is ItemData:
		match (item as ItemData).item_type:
			ItemData.ItemType.POTION:
				return "potion"
			ItemData.ItemType.QUEST, ItemData.ItemType.RELIC:
				return "quest"
			ItemData.ItemType.WEAPON:
				return "weapon"
			ItemData.ItemType.MATERIAL:
				return "material"
			_:
				return "generic"
	var n := String(host.name).to_lower()
	var scene_path := String(host.scene_file_path).to_lower()
	if n.contains("gold") or scene_path.contains("gold"):
		return "gold"
	if n.contains("potion") or scene_path.contains("potion"):
		return "potion"
	if n.contains("quest") or scene_path.contains("quest"):
		return "quest"
	return "generic"
