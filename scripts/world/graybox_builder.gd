class_name GrayboxBuilder
extends Node3D
## Builds authored Kenney visuals over the same collision volumes as the graybox layout.
## Gameplay footprints (floors, walls, gates) stay identical.

const TOWN := "res://assets/kenney_fantasy-town-kit_2.0/Models/GLB format/"
const FOREST := "res://assets/kenney_mini-forest_1.0/Models/GLB format/"
const DUNGEON := "res://assets/kenney_modular-dungeon-kit_1.0/Models/GLB format/"
const CAVE := "res://assets/kenney_modular-cave-kit_1.0/Models/GLB format/"
const GRAVE := "res://assets/kenney_graveyard-kit_5.0/Models/GLB format/"

var _scene_cache: Dictionary = {}


func build() -> void:
	_build_village()
	_build_path_to_forest()
	_build_forest()
	_build_dungeon()
	_build_boss_arena()


func _build_village() -> void:
	var root := _zone("VillageGeometry")
	# Collision footprint unchanged from graybox.
	_collider_box(root, Vector3(0, -0.5, 0), Vector3(48, 1, 40))
	_tile_models(
		root,
		TOWN + "road.glb",
		Vector3(0, 0.0, 0),
		Vector3(48, 1, 40),
		4.0,
		Vector3(4, 4, 4)
	)
	# Houses — same solid volumes as before.
	_collider_box(root, Vector3(-12, 1.5, -6), Vector3(6, 3, 6))
	_place_house(root, Vector3(-12, 0, -6), 6.0, true, true)
	_collider_box(root, Vector3(12, 1.5, -6), Vector3(6, 3, 6))
	_place_house(root, Vector3(12, 0, -6), 6.0, false, true)
	_collider_box(root, Vector3(-12, 1.5, 8), Vector3(5, 3, 5))
	_place_house(root, Vector3(-12, 0, 8), 5.0, true, false)
	_collider_box(root, Vector3(12, 1.5, 8), Vector3(5, 3, 5))
	_place_house(root, Vector3(12, 0, 8), 5.0, false, false)
	# Plaza landmark
	_collider_box(root, Vector3(0, 0.05, 0), Vector3(8, 0.1, 8))
	_model(root, TOWN + "fountain-round.glb", Vector3(0, 0.0, 0), 0.0, Vector3(2.5, 2.5, 2.5))
	_model(root, TOWN + "stall-red.glb", Vector3(6, 0.0, 4), -30.0, Vector3(2, 2, 2))
	_model(root, TOWN + "stall-green.glb", Vector3(-6, 0.0, 4), 30.0, Vector3(2, 2, 2))
	_model(root, TOWN + "cart.glb", Vector3(8, 0.0, -2), 90.0, Vector3(2, 2, 2))
	_model(root, TOWN + "lantern.glb", Vector3(-3, 0.0, -3), 0.0, Vector3(2, 2, 2))
	_model(root, TOWN + "lantern.glb", Vector3(3, 0.0, -3), 0.0, Vector3(2, 2, 2))
	# North gate
	_collider_box(root, Vector3(-4, 2, -19), Vector3(1.2, 4, 1.2))
	_collider_box(root, Vector3(4, 2, -19), Vector3(1.2, 4, 1.2))
	_model(root, TOWN + "pillar-stone.glb", Vector3(-4, 0.0, -19), 0.0, Vector3(2.2, 2.2, 2.2))
	_model(root, TOWN + "pillar-stone.glb", Vector3(4, 0.0, -19), 0.0, Vector3(2.2, 2.2, 2.2))
	_model(root, TOWN + "wall-arch.glb", Vector3(0, 0.0, -19), 0.0, Vector3(3.2, 2.4, 2.4))
	_model(root, TOWN + "hedge-gate.glb", Vector3(0, 0.0, -18.2), 0.0, Vector3(2.5, 2.5, 2.5))
	_label(root, Vector3(0, 3.5, 0), "VILLAGE")


func _build_path_to_forest() -> void:
	var root := _zone("PathGeometry")
	_collider_box(root, Vector3(0, -0.5, -32), Vector3(10, 1, 24))
	_tile_models(
		root,
		TOWN + "road.glb",
		Vector3(0, 0.0, -32),
		Vector3(10, 1, 24),
		3.0,
		Vector3(3, 3, 3)
	)
	for z in [-24.0, -32.0, -40.0]:
		_model(root, TOWN + "fence.glb", Vector3(-5.2, 0.0, z), 90.0, Vector3(2, 2, 2))
		_model(root, TOWN + "fence.glb", Vector3(5.2, 0.0, z), 90.0, Vector3(2, 2, 2))
		_model(root, TOWN + "lantern.glb", Vector3(-4.2, 0.0, z), 0.0, Vector3(1.8, 1.8, 1.8))
		_model(root, TOWN + "lantern.glb", Vector3(4.2, 0.0, z), 0.0, Vector3(1.8, 1.8, 1.8))


func _build_forest() -> void:
	var root := _zone("ForestGeometry")
	_collider_box(root, Vector3(0, -0.5, -70), Vector3(56, 1, 52))
	_tile_models(
		root,
		FOREST + "patch-grass.glb",
		Vector3(0, 0.0, -70),
		Vector3(56, 1, 52),
		5.0,
		Vector3(5, 5, 5)
	)
	# Trail through the forest toward the dungeon.
	_tile_models(
		root,
		FOREST + "patch-dirt.glb",
		Vector3(0, 0.02, -70),
		Vector3(8, 1, 48),
		4.0,
		Vector3(4, 4, 4)
	)
	var tree_spots := [
		Vector3(-18, 0, -58), Vector3(-10, 0, -64), Vector3(8, 0, -56),
		Vector3(16, 0, -72), Vector3(-20, 0, -80), Vector3(12, 0, -84),
		Vector3(-6, 0, -90), Vector3(20, 0, -62), Vector3(-14, 0, -74),
	]
	var i := 0
	for spot in tree_spots:
		var tree_path := FOREST + ("tree-high.glb" if i % 2 == 0 else "tree.glb")
		_model(root, tree_path, spot, float(i * 35), Vector3(2.4, 2.4, 2.4))
		_model(root, FOREST + "plant.glb", spot + Vector3(1.2, 0, 0.8), float(i * 20), Vector3(2, 2, 2))
		if i % 3 == 0:
			_model(root, FOREST + "rocks-low.glb", spot + Vector3(-1.4, 0, 1.1), 0.0, Vector3(2, 2, 2))
		i += 1
	_collider_box(root, Vector3(0, 0.05, -92), Vector3(8, 0.1, 8))
	_model(root, FOREST + "platform.glb", Vector3(0, 0.0, -92), 0.0, Vector3(3.5, 3.5, 3.5))
	_model(root, FOREST + "tent.glb", Vector3(-6, 0.0, -88), 20.0, Vector3(2.2, 2.2, 2.2))
	_model(root, FOREST + "flag.glb", Vector3(5, 0.0, -90), -15.0, Vector3(2, 2, 2))
	_label(root, Vector3(0, 3.5, -55), "FOREST")
	# Dungeon mouth — same collision volumes.
	_collider_box(root, Vector3(-5, 2, -96), Vector3(1.5, 4, 1.5))
	_collider_box(root, Vector3(5, 2, -96), Vector3(1.5, 4, 1.5))
	_collider_box(root, Vector3(0, 4.5, -96), Vector3(12, 1.2, 1.5))
	_model(root, CAVE + "gate-rock.glb", Vector3(0, 0.0, -96), 0.0, Vector3(3.5, 3.0, 3.0))


func _build_dungeon() -> void:
	var root := _zone("DungeonGeometry")
	_collider_box(root, Vector3(0, -0.5, -100), Vector3(12, 1, 12))
	_collider_box(root, Vector3(0, -0.5, -130), Vector3(18, 1, 64))
	_collider_box(root, Vector3(0, -0.5, -166), Vector3(12, 1, 12))
	_collider_box(root, Vector3(-9.5, 2.5, -130), Vector3(1, 5, 64))
	_collider_box(root, Vector3(9.5, 2.5, -130), Vector3(1, 5, 64))
	_collider_box(root, Vector3(0, 5.2, -130), Vector3(18, 0.6, 64))
	# Side chambers collisions unchanged.
	_collider_box(root, Vector3(-14, -0.5, -118), Vector3(10, 1, 12))
	_collider_box(root, Vector3(-14, 2.5, -112.5), Vector3(10, 5, 1))
	_collider_box(root, Vector3(-14, 2.5, -123.5), Vector3(10, 5, 1))
	_collider_box(root, Vector3(-19, 2.5, -118), Vector3(1, 5, 12))
	_collider_box(root, Vector3(14, -0.5, -140), Vector3(10, 1, 12))
	_collider_box(root, Vector3(14, 2.5, -134.5), Vector3(10, 5, 1))
	_collider_box(root, Vector3(14, 2.5, -145.5), Vector3(10, 5, 1))
	_collider_box(root, Vector3(19, 2.5, -140), Vector3(1, 5, 12))
	for z in [-110.0, -125.0, -145.0]:
		_collider_box(root, Vector3(-4, 2, z), Vector3(1.4, 4, 1.4))
		_collider_box(root, Vector3(4, 2, z), Vector3(1.4, 4, 1.4))
	_collider_box(root, Vector3(-4, 2, -161), Vector3(1.2, 4, 1.2))
	_collider_box(root, Vector3(4, 2, -161), Vector3(1.2, 4, 1.2))
	_collider_box(root, Vector3(0, 4.5, -161), Vector3(10, 1.2, 1.2))

	# Visual modules
	_model(root, DUNGEON + "corridor.glb", Vector3(0, 0.0, -100), 0.0, Vector3(3.0, 2.5, 3.0))
	var z_cursor := -108.0
	while z_cursor >= -158.0:
		_model(root, DUNGEON + "corridor-wide.glb", Vector3(0, 0.0, z_cursor), 0.0, Vector3(2.4, 2.2, 2.4))
		z_cursor -= 8.0
	_model(root, DUNGEON + "room-small.glb", Vector3(-14, 0.0, -118), 90.0, Vector3(2.6, 2.2, 2.6))
	_model(root, DUNGEON + "room-wide.glb", Vector3(14, 0.0, -140), -90.0, Vector3(2.6, 2.2, 2.6))
	for z in [-110.0, -125.0, -145.0]:
		_model(root, DUNGEON + "template-detail.glb", Vector3(-4, 0.0, z), 0.0, Vector3(2.2, 2.2, 2.2))
		_model(root, DUNGEON + "template-detail.glb", Vector3(4, 0.0, z), 180.0, Vector3(2.2, 2.2, 2.2))
	_model(root, DUNGEON + "gate.glb", Vector3(0, 0.0, -161), 0.0, Vector3(3.2, 2.6, 2.6))
	_model(root, DUNGEON + "gate-door.glb", Vector3(0, 0.0, -160.2), 0.0, Vector3(3.0, 2.5, 2.5))
	_model(root, CAVE + "corridor-transition.glb", Vector3(0, 0.0, -166), 0.0, Vector3(3.0, 2.4, 3.0))
	_model(root, GRAVE + "lantern-candle.glb", Vector3(-6, 0.0, -120), 0.0, Vector3(2, 2, 2))
	_model(root, GRAVE + "lantern-candle.glb", Vector3(6, 0.0, -140), 0.0, Vector3(2, 2, 2))
	_label(root, Vector3(0, 3.2, -108), "DUNGEON")


func _build_boss_arena() -> void:
	var root := _zone("BossArenaGeometry")
	_collider_box(root, Vector3(0, -0.5, -188), Vector3(36, 1, 36))
	_collider_box(root, Vector3(-18.5, 3, -188), Vector3(1, 6, 36))
	_collider_box(root, Vector3(18.5, 3, -188), Vector3(1, 6, 36))
	_collider_box(root, Vector3(0, 3, -205.5), Vector3(36, 6, 1))
	_collider_box(root, Vector3(-10, 3, -170.5), Vector3(16, 6, 1))
	_collider_box(root, Vector3(10, 3, -170.5), Vector3(16, 6, 1))
	_collider_box(root, Vector3(0, 0.15, -188), Vector3(10, 0.3, 10))

	_tile_models(
		root,
		CAVE + "template-floor.glb",
		Vector3(0, 0.0, -188),
		Vector3(36, 1, 36),
		4.0,
		Vector3(4, 4, 4)
	)
	_model(root, CAVE + "template-floor-layer-raised.glb", Vector3(0, 0.0, -188), 0.0, Vector3(4.5, 2.0, 4.5))
	# Rim decoration (visual only; colliders already match graybox).
	for z in [-176.0, -188.0, -200.0]:
		_model(root, CAVE + "template-wall.glb", Vector3(-17.5, 0.0, z), 90.0, Vector3(2.4, 2.6, 2.4))
		_model(root, CAVE + "template-wall.glb", Vector3(17.5, 0.0, z), -90.0, Vector3(2.4, 2.6, 2.4))
	_model(root, CAVE + "gate-rock.glb", Vector3(0, 0.0, -204), 180.0, Vector3(4.0, 3.2, 3.2))
	_model(root, CAVE + "template-wall-corner.glb", Vector3(-16, 0.0, -170), 0.0, Vector3(2.5, 2.6, 2.5))
	_model(root, CAVE + "template-wall-corner.glb", Vector3(16, 0.0, -170), -90.0, Vector3(2.5, 2.6, 2.5))
	_model(root, GRAVE + "column-large.glb", Vector3(-12, 0.0, -180), 0.0, Vector3(2.2, 2.2, 2.2))
	_model(root, GRAVE + "column-large.glb", Vector3(12, 0.0, -180), 0.0, Vector3(2.2, 2.2, 2.2))
	_model(root, GRAVE + "fire-basket.glb", Vector3(-8, 0.0, -176), 0.0, Vector3(2.2, 2.2, 2.2))
	_model(root, GRAVE + "fire-basket.glb", Vector3(8, 0.0, -176), 0.0, Vector3(2.2, 2.2, 2.2))
	_model(root, GRAVE + "lantern-candle.glb", Vector3(-10, 0.0, -196), 0.0, Vector3(2, 2, 2))
	_model(root, GRAVE + "lantern-candle.glb", Vector3(10, 0.0, -196), 0.0, Vector3(2, 2, 2))
	_label(root, Vector3(0, 4.0, -175), "BOSS ARENA")


func _place_house(parent: Node, origin: Vector3, footprint: float, wood: bool, chimney: bool) -> void:
	var wall := TOWN + ("wall-wood.glb" if wood else "wall.glb")
	var door := TOWN + ("wall-wood-doorway-square.glb" if wood else "wall-doorway-square.glb")
	var roof := TOWN + ("roof-gable.glb" if wood else "roof-high-gable.glb")
	var s := footprint * 0.42
	var half := footprint * 0.45
	_model(parent, wall, origin + Vector3(-half, 0, 0), 90.0, Vector3(s, s * 1.1, s))
	_model(parent, wall, origin + Vector3(half, 0, 0), -90.0, Vector3(s, s * 1.1, s))
	_model(parent, wall, origin + Vector3(0, 0, -half), 0.0, Vector3(s, s * 1.1, s))
	_model(parent, door, origin + Vector3(0, 0, half), 180.0, Vector3(s, s * 1.1, s))
	_model(parent, roof, origin + Vector3(0, footprint * 0.55, 0), 0.0, Vector3(s * 1.15, s, s * 1.15))
	if chimney:
		_model(parent, TOWN + "chimney.glb", origin + Vector3(footprint * 0.2, footprint * 0.7, -footprint * 0.1), 0.0, Vector3(s, s, s))


func _zone(zone_name: String) -> Node3D:
	var node := Node3D.new()
	node.name = zone_name
	add_child(node)
	return node


func _collider_box(parent: Node, pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	parent.add_child(body)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)


func _model(
	parent: Node,
	path: String,
	pos: Vector3,
	rot_y_deg: float = 0.0,
	model_scale: Vector3 = Vector3.ONE
) -> Node3D:
	var packed := _load_scene(path)
	if packed == null:
		return null
	var node := packed.instantiate()
	parent.add_child(node)
	if node is Node3D:
		var n3 := node as Node3D
		n3.position = pos
		n3.rotation_degrees.y = rot_y_deg
		n3.scale = model_scale
		return n3
	return null


func _tile_models(
	parent: Node,
	path: String,
	center: Vector3,
	area_size: Vector3,
	step: float,
	model_scale: Vector3
) -> void:
	var half_x := area_size.x * 0.5
	var half_z := area_size.z * 0.5
	var x := -half_x + step * 0.5
	while x <= half_x - step * 0.25:
		var z := -half_z + step * 0.5
		while z <= half_z - step * 0.25:
			_model(parent, path, center + Vector3(x, 0.0, z), 0.0, model_scale)
			z += step
		x += step


func _load_scene(path: String) -> PackedScene:
	if _scene_cache.has(path):
		return _scene_cache[path] as PackedScene
	if not ResourceLoader.exists(path):
		push_warning("GrayboxBuilder missing asset: %s" % path)
		return null
	var packed := load(path) as PackedScene
	_scene_cache[path] = packed
	return packed


func _label(parent: Node, pos: Vector3, text: String) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 64
	label.pixel_size = 0.02
	label.position = pos
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color(0.92, 0.88, 0.75)
	parent.add_child(label)
