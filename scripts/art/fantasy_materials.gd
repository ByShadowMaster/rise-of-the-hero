class_name FantasyMaterials
extends RefCounted
## Reusable Kenney Retro Fantasy materials for custom meshes (terrain slabs, plazas, props).
## Modular Kenney GLB kits keep their own colormap atlases — do not override those.

const TEX_ROOT := "res://assets/kenney_retro-textures-fantasy/PNG/"
const MAT_ROOT := "res://materials/fantasy/"

const FLOOR_GRASS := MAT_ROOT + "floor_grass.tres"
const FLOOR_STONE := MAT_ROOT + "floor_stone.tres"
const FLOOR_WOOD := MAT_ROOT + "floor_wood.tres"
const FLOOR_DUNGEON := MAT_ROOT + "floor_dungeon.tres"
const WALL_BRICK := MAT_ROOT + "wall_brick.tres"
const WALL_STONE := MAT_ROOT + "wall_stone.tres"
const ROOF_THATCH := MAT_ROOT + "roof_thatch.tres"
const DOOR_WOOD := MAT_ROOT + "door_wood.tres"


static func load_material(path: String) -> StandardMaterial3D:
	if not ResourceLoader.exists(path):
		return null
	return load(path) as StandardMaterial3D


static func make_textured_plane(
	material_path: String,
	size: Vector2 = Vector2(4.0, 4.0),
	y: float = 0.02
) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = size
	mesh_instance.mesh = plane
	mesh_instance.position.y = y
	var mat := load_material(material_path)
	if mat != null:
		mesh_instance.material_override = mat
	return mesh_instance
