class_name OpenWorldBuilder
extends Node3D
## Builds a finite, hand-authored seamless open world (terrain + landmarks).
## Heights come from authored keys + road/river sculpting — not noise generation.

const TOWN := "res://assets/kenney_fantasy-town-kit/Models/GLB format/"
const FOREST := "res://assets/kenney_mini-forest/Models/GLB format/"
const DUNGEON := "res://assets/kenney_modular-dungeon-kit/Models/GLB format/"
const CAVE := "res://assets/kenney_modular-cave-kit/Models/GLB format/"
const GRAVE := "res://assets/kenney_graveyard-kit/Models/GLB format/"
const NATURE := "res://assets/kenney_nature-kit/Models/GLTF format/"
const CASTLE := "res://assets/kenney_castle-kit/Models/GLB format/"
const MINI_DUNGEON := "res://assets/kenney_mini-dungeon/Models/GLB format/"

var _scene_cache: Dictionary = {}
var _heights: PackedFloat32Array = PackedFloat32Array()
var _chunks: Dictionary = {}


func build(chunks_root: Node3D) -> void:
	_create_chunks(chunks_root)
	_compute_heights()
	_build_terrain_mesh()
	_build_river()
	_build_roads_and_bridge()
	_build_village()
	_build_forest_props()
	_build_cave_region()
	_build_ruins()
	_build_swamp()
	_build_corrupted()
	_build_demon_castle()
	_build_landmarks()
	_label_regions()


func sample_height(world_x: float, world_z: float) -> float:
	if _heights.is_empty():
		return _authored_height(world_x, world_z)
	var local_x := (world_x - OpenWorldLayout.ORIGIN.x) / OpenWorldLayout.CELL_SIZE
	var local_z := (world_z - OpenWorldLayout.ORIGIN.z) / OpenWorldLayout.CELL_SIZE
	var x0 := clampi(int(floor(local_x)), 0, OpenWorldLayout.GRID_WIDTH - 1)
	var z0 := clampi(int(floor(local_z)), 0, OpenWorldLayout.GRID_DEPTH - 1)
	var x1 := mini(x0 + 1, OpenWorldLayout.GRID_WIDTH)
	var z1 := mini(z0 + 1, OpenWorldLayout.GRID_DEPTH)
	var tx := clampf(local_x - float(x0), 0.0, 1.0)
	var tz := clampf(local_z - float(z0), 0.0, 1.0)
	var h00 := _height_at(x0, z0)
	var h10 := _height_at(x1, z0)
	var h01 := _height_at(x0, z1)
	var h11 := _height_at(x1, z1)
	var h0 := lerpf(h00, h10, tx)
	var h1 := lerpf(h01, h11, tx)
	return lerpf(h0, h1, tz)


func snap_node(node: Node3D, y_offset: float = 0.0) -> void:
	if node == null:
		return
	var p := node.global_position
	p.y = sample_height(p.x, p.z) + y_offset
	node.global_position = p


func _create_chunks(chunks_root: Node3D) -> void:
	_chunks.clear()
	for region in OpenWorldLayout.REGIONS:
		var chunk := WorldChunk.new()
		chunk.name = "Chunk_%s" % String(region["id"])
		chunk.chunk_id = region["id"]
		chunk.display_name = region["name"]
		var center: Vector2 = region["center"]
		var half: Vector2 = region["half"]
		chunk.position = Vector3(center.x, 8.0, center.y)
		chunk.bounds_size = Vector3(half.x * 2.4, 48.0, half.y * 2.4)
		chunk.always_loaded = region["id"] == &"village"
		chunks_root.add_child(chunk)
		_chunks[region["id"]] = chunk


func _chunk_content(region_id: StringName) -> Node3D:
	var chunk: WorldChunk = _chunks.get(region_id) as WorldChunk
	if chunk == null:
		return self
	return chunk.get_content_root()


func _compute_heights() -> void:
	var w := OpenWorldLayout.GRID_WIDTH + 1
	var d := OpenWorldLayout.GRID_DEPTH + 1
	_heights.resize(w * d)
	for zi in d:
		for xi in w:
			var xz := OpenWorldLayout.grid_to_world(xi, zi)
			_heights[zi * w + xi] = _authored_height(xz.x, xz.y)


func _height_at(xi: int, zi: int) -> float:
	var w := OpenWorldLayout.GRID_WIDTH + 1
	return _heights[zi * w + xi]


func _authored_height(world_x: float, world_z: float) -> float:
	# Inverse-distance blend of authored keys (deterministic interpolation).
	var num := 0.0
	var den := 0.0
	for key: Vector3 in OpenWorldLayout.HEIGHT_KEYS:
		var dx: float = world_x - key.x
		var dz: float = world_z - key.z
		var dist_sq: float = dx * dx + dz * dz
		if dist_sq < 0.25:
			return key.y
		var weight: float = 1.0 / dist_sq
		num += key.y * weight
		den += weight
	var h := num / maxf(den, 0.0001)
	h = _sculpt_road(world_x, world_z, h)
	h = _sculpt_river(world_x, world_z, h)
	h = _sculpt_rim(world_x, world_z, h)
	return h


func _sculpt_road(world_x: float, world_z: float, h: float) -> float:
	var dist := _distance_to_polylines(
		Vector2(world_x, world_z),
		[OpenWorldLayout.ROAD_PATH, OpenWorldLayout.ROAD_CAVE_SPUR, OpenWorldLayout.ROAD_SWAMP_SPUR]
	)
	if dist > 7.0:
		return h
	var t := 1.0 - dist / 7.0
	var target := h * (1.0 - t * 0.35) + 2.0 * t * 0.35
	# Prefer gentle grades along roads.
	return lerpf(h, target, t * 0.85)


func _sculpt_river(world_x: float, world_z: float, h: float) -> float:
	var dist := _distance_to_polyline(Vector2(world_x, world_z), OpenWorldLayout.RIVER_PATH)
	if dist > 10.0:
		return h
	var cut := smoothstep(10.0, 0.0, dist) * 3.2
	return h - cut


func _sculpt_rim(world_x: float, world_z: float, h: float) -> float:
	# Soft containment walls near map edges — finite island, not infinite spill.
	var min_x := OpenWorldLayout.ORIGIN.x + 8.0
	var max_x := OpenWorldLayout.ORIGIN.x + float(OpenWorldLayout.GRID_WIDTH) * OpenWorldLayout.CELL_SIZE - 8.0
	var min_z := OpenWorldLayout.ORIGIN.z + 8.0
	var max_z := OpenWorldLayout.ORIGIN.z + float(OpenWorldLayout.GRID_DEPTH) * OpenWorldLayout.CELL_SIZE - 8.0
	var edge := minf(minf(world_x - min_x, max_x - world_x), minf(world_z - min_z, max_z - world_z))
	if edge >= 24.0:
		return h
	var raise := (1.0 - clampf(edge / 24.0, 0.0, 1.0)) * 10.0
	return h + raise


func _build_terrain_mesh() -> void:
	var root := Node3D.new()
	root.name = "Terrain"
	add_child(root)
	var w := OpenWorldLayout.GRID_WIDTH
	var d := OpenWorldLayout.GRID_DEPTH
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	verts.resize((w + 1) * (d + 1))
	normals.resize((w + 1) * (d + 1))
	colors.resize((w + 1) * (d + 1))
	uvs.resize((w + 1) * (d + 1))
	const UV_TILE := 0.12
	for zi in d + 1:
		for xi in w + 1:
			var xz := OpenWorldLayout.grid_to_world(xi, zi)
			var y := _height_at(xi, zi)
			var idx := zi * (w + 1) + xi
			verts[idx] = Vector3(xz.x, y, xz.y)
			colors[idx] = _biome_color(xz)
			uvs[idx] = Vector2(xz.x * UV_TILE, xz.y * UV_TILE)
	for zi in d + 1:
		for xi in w + 1:
			var idx := zi * (w + 1) + xi
			var x0 := maxi(xi - 1, 0)
			var x1 := mini(xi + 1, w)
			var z0 := maxi(zi - 1, 0)
			var z1 := mini(zi + 1, d)
			var hx := verts[zi * (w + 1) + x1] - verts[zi * (w + 1) + x0]
			var hz := verts[z1 * (w + 1) + xi] - verts[z0 * (w + 1) + xi]
			normals[idx] = hz.cross(hx).normalized()
	for zi in d:
		for xi in w:
			var i00 := zi * (w + 1) + xi
			var i10 := i00 + 1
			var i01 := i00 + (w + 1)
			var i11 := i01 + 1
			indices.append_array([i00, i10, i11, i00, i11, i01])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.92
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	const GRASS_TEX := "res://assets/kenney_retro-textures-fantasy/PNG/floor_ground_grass.png"
	if ResourceLoader.exists(GRASS_TEX):
		mat.albedo_texture = load(GRASS_TEX) as Texture2D
	mesh_instance.material_override = mat
	root.add_child(mesh_instance)
	# Trimesh matches authored mesh verts exactly (avoids heightmap transform quirks).
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	root.add_child(body)
	var collision := CollisionShape3D.new()
	collision.shape = mesh.create_trimesh_shape()
	body.add_child(collision)


func _biome_color(xz: Vector2) -> Color:
	var region := OpenWorldLayout.region_at(xz)
	match String(region.get("id", &"")):
		"village":
			return Color(0.45, 0.5, 0.32)
		"forest":
			return Color(0.22, 0.38, 0.2)
		"cave":
			return Color(0.38, 0.36, 0.32)
		"ruins":
			return Color(0.42, 0.4, 0.34)
		"swamp":
			return Color(0.24, 0.34, 0.22)
		"corrupted":
			return Color(0.28, 0.18, 0.26)
		"demon_castle":
			return Color(0.2, 0.16, 0.18)
		_:
			return Color(0.3, 0.35, 0.25)


func _build_river() -> void:
	var root := Node3D.new()
	root.name = "River"
	add_child(root)
	var path := OpenWorldLayout.RIVER_PATH
	for i in path.size() - 1:
		var a: Vector2 = path[i]
		var b: Vector2 = path[i + 1]
		var mid := (a + b) * 0.5
		var dir := b - a
		var length := dir.length()
		if length < 0.1:
			continue
		var angle := atan2(dir.x, dir.y)
		var y := sample_height(mid.x, mid.y) - 0.35
		var water := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(14.0, 0.25, length + 2.0)
		water.mesh = box
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.18, 0.32, 0.42, 0.85)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.roughness = 0.15
		mat.metallic = 0.2
		water.material_override = mat
		water.position = Vector3(mid.x, y, mid.y)
		water.rotation.y = angle
		root.add_child(water)


func _build_roads_and_bridge() -> void:
	var roads := Node3D.new()
	roads.name = "Roads"
	add_child(roads)
	_place_road_polyline(roads, OpenWorldLayout.ROAD_PATH)
	_place_road_polyline(roads, OpenWorldLayout.ROAD_CAVE_SPUR)
	_place_road_polyline(roads, OpenWorldLayout.ROAD_SWAMP_SPUR)
	_build_bridge(roads)


func _place_road_polyline(parent: Node, path: Array[Vector2]) -> void:
	for i in path.size() - 1:
		var a: Vector2 = path[i]
		var b: Vector2 = path[i + 1]
		var steps := maxi(1, int(a.distance_to(b) / 6.0))
		for s in steps:
			var t := (float(s) + 0.5) / float(steps)
			var p := a.lerp(b, t)
			var y := sample_height(p.x, p.y) + 0.03
			var dir := (b - a).normalized()
			var yaw := rad_to_deg(atan2(dir.x, dir.y))
			_model(parent, TOWN + "road.glb", Vector3(p.x, y, p.y), yaw, Vector3(2.2, 1.0, 2.2))


func _build_bridge(parent: Node) -> void:
	var c := OpenWorldLayout.BRIDGE_CENTER
	var y := sample_height(c.x, c.z) + 0.5
	_collider_box(parent, Vector3(c.x, y + 0.4, c.z), Vector3(8, 0.8, 16))
	_model(parent, FOREST + "bridge.glb", Vector3(c.x, y, c.z), 0.0, Vector3(2.5, 2.2, 2.8))
	_model(parent, TOWN + "pillar-stone.glb", Vector3(c.x - 3.5, y - 1.0, c.z - 5.0), 0.0, Vector3(2, 2.5, 2))
	_model(parent, TOWN + "pillar-stone.glb", Vector3(c.x + 3.5, y - 1.0, c.z - 5.0), 0.0, Vector3(2, 2.5, 2))
	_model(parent, TOWN + "pillar-stone.glb", Vector3(c.x - 3.5, y - 1.0, c.z + 5.0), 0.0, Vector3(2, 2.5, 2))
	_model(parent, TOWN + "pillar-stone.glb", Vector3(c.x + 3.5, y - 1.0, c.z + 5.0), 0.0, Vector3(2, 2.5, 2))


func _build_village() -> void:
	var root := _chunk_content(&"village")
	var plaza := Vector2(0, 42)
	var y := sample_height(plaza.x, plaza.y)
	_place_fantasy_floor(root, Vector3(plaza.x, y + 0.03, plaza.y), Vector2(22.0, 18.0), FantasyMaterials.FLOOR_STONE)
	_place_house(root, Vector3(-14, y, 36), 6.0, true, true)
	_collider_box(root, Vector3(-14, y + 1.5, 36), Vector3(6, 3, 6))
	_place_house(root, Vector3(14, y, 36), 6.0, false, true)
	_collider_box(root, Vector3(14, y + 1.5, 36), Vector3(6, 3, 6))
	_place_house(root, Vector3(-14, y, 52), 5.0, true, false)
	_collider_box(root, Vector3(-14, y + 1.5, 52), Vector3(5, 3, 5))
	_place_house(root, Vector3(14, y, 52), 5.0, false, false)
	_collider_box(root, Vector3(14, y + 1.5, 52), Vector3(5, 3, 5))
	_place_house(root, Vector3(-22, y, 44), 4.5, true, true)
	_collider_box(root, Vector3(-22, y + 1.4, 44), Vector3(4.5, 2.8, 4.5))
	_place_house(root, Vector3(22, y, 44), 4.5, false, false)
	_collider_box(root, Vector3(22, y + 1.4, 44), Vector3(4.5, 2.8, 4.5))
	_model(root, TOWN + "fountain-round.glb", Vector3(0, y, 42), 0.0, Vector3(2.4, 2.4, 2.4))
	_model(root, TOWN + "stall-red.glb", Vector3(6, y, 46), -25.0, Vector3(2, 2, 2))
	_model(root, TOWN + "stall-green.glb", Vector3(-6, y, 46), 25.0, Vector3(2, 2, 2))
	_model(root, TOWN + "stall-bench.glb", Vector3(0, y, 48), 0.0, Vector3(2, 2, 2))
	_model(root, TOWN + "cart.glb", Vector3(8, y, 38), 90.0, Vector3(2, 2, 2))
	_model(root, TOWN + "blade.glb", Vector3(10, y + 0.4, 36), 40.0, Vector3(1.5, 1.5, 1.5))
	_model(root, MINI_DUNGEON + "weapon-sword.glb", Vector3(11, y + 0.35, 37), -20.0, Vector3(1.4, 1.4, 1.4))
	_model(root, MINI_DUNGEON + "barrel.glb", Vector3(-8, y, 40), 15.0, Vector3(1.8, 1.8, 1.8))
	_model(root, MINI_DUNGEON + "barrel.glb", Vector3(-9.2, y, 41), -10.0, Vector3(1.6, 1.6, 1.6))
	_model(root, TOWN + "lantern.glb", Vector3(-4, y, 38), 0.0, Vector3(2, 2, 2))
	_model(root, TOWN + "lantern.glb", Vector3(4, y, 38), 0.0, Vector3(2, 2, 2))
	_model(root, TOWN + "lantern.glb", Vector3(-10, y, 50), 0.0, Vector3(1.8, 1.8, 1.8))
	_model(root, TOWN + "lantern.glb", Vector3(10, y, 50), 0.0, Vector3(1.8, 1.8, 1.8))
	_model(root, TOWN + "wall-arch.glb", Vector3(0, y, 18), 0.0, Vector3(3.0, 2.4, 2.4))
	_model(root, TOWN + "hedge-gate.glb", Vector3(0, y, 19), 0.0, Vector3(2.4, 2.4, 2.4))
	_model(root, TOWN + "fence.glb", Vector3(-18, y, 30), 90.0, Vector3(2, 2, 2))
	_model(root, TOWN + "fence.glb", Vector3(18, y, 30), 90.0, Vector3(2, 2, 2))
	_model(root, TOWN + "hedge.glb", Vector3(-12, y, 28), 0.0, Vector3(2, 2, 2))
	_model(root, TOWN + "hedge.glb", Vector3(12, y, 28), 0.0, Vector3(2, 2, 2))
	_model(root, TOWN + "tree.glb", Vector3(-20, y, 56), 20.0, Vector3(2.2, 2.2, 2.2))
	_model(root, TOWN + "tree-high.glb", Vector3(20, y, 56), -15.0, Vector3(2.2, 2.2, 2.2))
	_model(root, NATURE + "flower_yellowA.glb", Vector3(-2, y, 40), 0.0, Vector3(2.5, 2.5, 2.5))
	_model(root, NATURE + "flower_redA.glb", Vector3(2.5, y, 41), 30.0, Vector3(2.5, 2.5, 2.5))
	_model(root, NATURE + "flower_purpleA.glb", Vector3(-3, y, 44), -20.0, Vector3(2.5, 2.5, 2.5))
	_model(root, NATURE + "pot_large.glb", Vector3(5, y, 50), 0.0, Vector3(2.0, 2.0, 2.0))
	_model(root, NATURE + "pot_small.glb", Vector3(-5, y, 50), 0.0, Vector3(2.0, 2.0, 2.0))
	_model(root, GRAVE + "bench.glb", Vector3(-3, y, 44), 90.0, Vector3(2, 2, 2))
	_model(root, GRAVE + "bench.glb", Vector3(3, y, 44), -90.0, Vector3(2, 2, 2))


func _build_forest_props() -> void:
	var root := _chunk_content(&"forest")
	var i := 0
	for cluster in OpenWorldLayout.TREE_CLUSTERS:
		var center: Vector2 = cluster["center"]
		var radius: float = cluster["radius"]
		var count: int = cluster["count"]
		for n in count:
			var angle := TAU * float(n) / float(count) + float(i) * 0.17
			var ring := radius * (0.45 + 0.5 * float((n + i) % 3) / 2.0)
			var p := center + Vector2(cos(angle), sin(angle)) * ring
			# Keep path clear.
			if _distance_to_polylines(p, [OpenWorldLayout.ROAD_PATH, OpenWorldLayout.ROAD_CAVE_SPUR]) < 6.0:
				continue
			var y := sample_height(p.x, p.y)
			var tree := FOREST + ("tree-high.glb" if (n + i) % 2 == 0 else "tree.glb")
			if (n + i) % 5 == 0:
				tree = NATURE + ("tree_detailed.glb" if (n % 2 == 0) else "tree_default_dark.glb")
			_model(root, tree, Vector3(p.x, y, p.y), float(n * 40), Vector3(2.3, 2.3, 2.3))
			if n % 3 == 0:
				_model(root, FOREST + "plant.glb", Vector3(p.x + 1.2, y, p.y + 0.8), float(n * 15), Vector3(2, 2, 2))
			if n % 4 == 0:
				_model(root, NATURE + "mushroom_red.glb", Vector3(p.x - 0.8, y, p.y + 1.0), float(n * 10), Vector3(2.2, 2.2, 2.2))
			if n % 5 == 0:
				_model(root, NATURE + "plant_bushDetailed.glb", Vector3(p.x + 1.5, y, p.y - 1.0), float(n * 25), Vector3(2.0, 2.0, 2.0))
			if n % 6 == 0:
				_model(root, FOREST + "rocks-low.glb", Vector3(p.x - 1.5, y, p.y - 0.6), float(n * 12), Vector3(2.2, 2.2, 2.2))
		i += 1
	# Dense treeline walls (occlusion → larger feel).
	for z in [-25.0, -50.0, -80.0, -110.0, -140.0]:
		for x in [-70.0, -60.0, 60.0, 70.0]:
			var y := sample_height(x, z)
			_model(root, FOREST + "tree-high.glb", Vector3(x, y, z), z * 3.0, Vector3(2.6, 2.8, 2.6))
	# Camp clearing accents
	var camp := Vector2(-18, -70)
	var cy := sample_height(camp.x, camp.y)
	_model(root, FOREST + "tent.glb", Vector3(camp.x, cy, camp.y), 25.0, Vector3(2.4, 2.4, 2.4))
	_model(root, FOREST + "flag.glb", Vector3(camp.x + 4.0, cy, camp.y - 2.0), -15.0, Vector3(2, 2, 2))
	_model(root, NATURE + "campfire_stones.glb", Vector3(camp.x + 1.5, cy, camp.y + 2.0), 0.0, Vector3(2.5, 2.5, 2.5))
	_model(root, NATURE + "log.glb", Vector3(camp.x - 2.0, cy, camp.y + 1.5), 40.0, Vector3(2.2, 2.2, 2.2))
	_model(root, FOREST + "weapon-bow.glb", Vector3(camp.x + 3.0, cy + 0.2, camp.y + 1.0), 90.0, Vector3(1.8, 1.8, 1.8))


func _build_cave_region() -> void:
	var root := _chunk_content(&"cave")
	var mouth := Vector2(148, -95)
	var y := sample_height(mouth.x, mouth.y)
	_place_fantasy_floor(root, Vector3(mouth.x + 12.0, y + 0.04, mouth.y + 4.0), Vector2(16.0, 14.0), FantasyMaterials.FLOOR_DUNGEON)
	_model(root, CAVE + "gate-rock.glb", Vector3(mouth.x, y, mouth.y), -90.0, Vector3(3.5, 3.2, 3.2))
	_model(root, CAVE + "corridor.glb", Vector3(mouth.x + 8.0, y, mouth.y), -90.0, Vector3(2.6, 2.4, 2.6))
	_model(root, CAVE + "room-small.glb", Vector3(mouth.x + 18.0, y, mouth.y - 6.0), 0.0, Vector3(2.4, 2.2, 2.4))
	_model(root, CAVE + "room-large.glb", Vector3(mouth.x + 28.0, y, mouth.y + 4.0), 90.0, Vector3(2.2, 2.0, 2.2))
	_model(root, DUNGEON + "corridor-wide.glb", Vector3(mouth.x + 10.0, y, mouth.y + 10.0), 0.0, Vector3(2.2, 2.0, 2.2))
	_model(root, DUNGEON + "room-small.glb", Vector3(mouth.x + 16.0, y, mouth.y + 16.0), 0.0, Vector3(2.0, 1.9, 2.0))
	_model(root, MINI_DUNGEON + "column.glb", Vector3(mouth.x + 6.0, y, mouth.y + 8.0), 0.0, Vector3(2.2, 2.4, 2.2))
	_model(root, MINI_DUNGEON + "column.glb", Vector3(mouth.x + 14.0, y, mouth.y + 8.0), 0.0, Vector3(2.2, 2.4, 2.2))
	_model(root, MINI_DUNGEON + "barrel.glb", Vector3(mouth.x + 12.0, y, mouth.y + 2.0), 20.0, Vector3(1.8, 1.8, 1.8))
	_model(root, MINI_DUNGEON + "chest.glb", Vector3(mouth.x + 20.0, y, mouth.y - 4.0), -30.0, Vector3(1.6, 1.6, 1.6))
	_model(root, GRAVE + "lantern-candle.glb", Vector3(mouth.x + 6.0, y, mouth.y + 4.0), 0.0, Vector3(2, 2, 2))
	_model(root, GRAVE + "lantern-candle.glb", Vector3(mouth.x + 12.0, y, mouth.y - 2.0), 0.0, Vector3(2, 2, 2))
	_model(root, FOREST + "rocks-low.glb", Vector3(mouth.x - 6.0, y, mouth.y + 8.0), 20.0, Vector3(2.5, 2.5, 2.5))
	_model(root, FOREST + "rocks-high.glb", Vector3(mouth.x - 4.0, y, mouth.y - 6.0), -15.0, Vector3(2.6, 2.6, 2.6))
	_model(root, NATURE + "cliff_cave_rock.glb", Vector3(mouth.x - 10.0, y, mouth.y), 90.0, Vector3(2.0, 2.0, 2.0))
	_model(root, NATURE + "stone_largeA.glb", Vector3(mouth.x + 2.0, y, mouth.y + 12.0), 10.0, Vector3(2.4, 2.4, 2.4))
	_model(root, NATURE + "stone_largeB.glb", Vector3(mouth.x + 4.0, y, mouth.y - 10.0), -25.0, Vector3(2.2, 2.2, 2.2))


func _build_ruins() -> void:
	var root := _chunk_content(&"ruins")
	var c := Vector2(0, -225)
	var y := sample_height(c.x, c.y)
	var ruin_offsets: Array[Vector2] = [
		Vector2(-12, -8), Vector2(12, -6), Vector2(-8, 10), Vector2(10, 12), Vector2(0, -16),
		Vector2(-20, 4), Vector2(18, -14), Vector2(6, 18)
	]
	for offset in ruin_offsets:
		var p: Vector2 = c + offset
		var hy := sample_height(p.x, p.y)
		_model(root, GRAVE + "column-large.glb", Vector3(p.x, hy, p.y), offset.x * 5.0, Vector3(2.2, 2.4, 2.2))
	_model(root, DUNGEON + "gate.glb", Vector3(0, y, -205), 0.0, Vector3(3.0, 2.6, 2.6))
	_model(root, GRAVE + "crypt.glb", Vector3(-18, sample_height(-18, -235), -235), 15.0, Vector3(2.5, 2.5, 2.5))
	_model(root, GRAVE + "crypt.glb", Vector3(16, sample_height(16, -240), -240), -20.0, Vector3(2.3, 2.3, 2.3))
	_model(root, TOWN + "wall.glb", Vector3(16, sample_height(16, -218), -218), 90.0, Vector3(2.5, 2.2, 2.5))
	_model(root, TOWN + "wall.glb", Vector3(-16, sample_height(-16, -218), -218), 90.0, Vector3(2.5, 2.2, 2.5))
	_model(root, CASTLE + "wall-corner.glb", Vector3(-24, sample_height(-24, -230), -230), 0.0, Vector3(2.2, 2.2, 2.2))
	_model(root, CASTLE + "wall.glb", Vector3(0, sample_height(0, -248), -248), 0.0, Vector3(2.4, 2.0, 2.4))
	_model(root, CASTLE + "tower-square-base.glb", Vector3(22, sample_height(22, -232), -232), 15.0, Vector3(2.0, 2.2, 2.0))
	_model(root, CASTLE + "stairs-stone.glb", Vector3(-6, sample_height(-6, -215), -215), 0.0, Vector3(2.2, 2.0, 2.2))
	_model(root, MINI_DUNGEON + "banner.glb", Vector3(-4, sample_height(-4, -210), -210), 0.0, Vector3(2.0, 2.0, 2.0))
	_model(root, MINI_DUNGEON + "banner.glb", Vector3(4, sample_height(4, -210), -210), 0.0, Vector3(2.0, 2.0, 2.0))
	_model(root, GRAVE + "gravestone-bevel.glb", Vector3(-10, sample_height(-10, -228), -228), 10.0, Vector3(2, 2, 2))
	_model(root, GRAVE + "gravestone-bevel.glb", Vector3(8, sample_height(8, -232), -232), -15.0, Vector3(2, 2, 2))
	_model(root, GRAVE + "coffin-old.glb", Vector3(12, sample_height(12, -222), -222), 45.0, Vector3(2.0, 2.0, 2.0))
	_model(root, GRAVE + "fire-basket.glb", Vector3(-5, sample_height(-5, -220), -220), 0.0, Vector3(2.0, 2.0, 2.0))
	_model(root, GRAVE + "fire-basket.glb", Vector3(5, sample_height(5, -220), -220), 0.0, Vector3(2.0, 2.0, 2.0))


func _build_swamp() -> void:
	var root := _chunk_content(&"swamp")
	var c := Vector2(-150, -200)
	for i in 12:
		var angle := float(i) * 0.7
		var p := c + Vector2(cos(angle), sin(angle)) * (8.0 + float(i) * 2.8)
		var y := sample_height(p.x, p.y)
		var tree_path := NATURE + ("tree_thin_dark.glb" if i % 2 == 0 else "tree_cone_dark.glb")
		if not ResourceLoader.exists(tree_path):
			tree_path = FOREST + "tree.glb"
		_model(root, tree_path, Vector3(p.x, y, p.y), angle * 40.0, Vector3(1.8, 1.6, 1.8))
		_model(root, FOREST + "plant.glb", Vector3(p.x + 1.5, y, p.y), angle * 20.0, Vector3(2.2, 1.8, 2.2))
		if i % 2 == 0:
			_model(root, NATURE + "mushroom_tanGroup.glb", Vector3(p.x - 1.0, y, p.y + 0.8), angle * 15.0, Vector3(2.0, 2.0, 2.0))
		if i % 3 == 0:
			_model(root, NATURE + "plant_bushLarge.glb", Vector3(p.x + 2.0, y, p.y - 1.2), angle * 10.0, Vector3(2.2, 1.8, 2.2))
	# Shallow marsh discs
	var marsh_offsets: Array[Vector2] = [Vector2(0, 0), Vector2(-12, 8), Vector2(10, -10), Vector2(-8, -14), Vector2(14, 6)]
	for offset in marsh_offsets:
		var p: Vector2 = c + offset
		var y := sample_height(p.x, p.y) - 0.15
		var puddle := MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.top_radius = 6.0
		disc.bottom_radius = 6.0
		disc.height = 0.15
		puddle.mesh = disc
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.2, 0.35, 0.22, 0.75)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		puddle.material_override = mat
		puddle.position = Vector3(p.x, y, p.y)
		root.add_child(puddle)
	_model(root, NATURE + "log_stack.glb", Vector3(c.x + 6, sample_height(c.x + 6, c.y + 4), c.y + 4), 25.0, Vector3(2.2, 2.2, 2.2))
	_model(root, NATURE + "stone_largeC.glb", Vector3(c.x - 10, sample_height(c.x - 10, c.y - 6), c.y - 6), -10.0, Vector3(2.4, 2.0, 2.4))
	_model(root, GRAVE + "lantern-candle.glb", Vector3(c.x, sample_height(c.x, c.y + 2), c.y + 2), 0.0, Vector3(2, 2, 2))


func _build_corrupted() -> void:
	var root := _chunk_content(&"corrupted")
	var c := Vector2(10, -335)
	var corrupt_offsets: Array[Vector2] = [
		Vector2(-20, -10), Vector2(18, 8), Vector2(-8, 20), Vector2(22, -18), Vector2(0, 0),
		Vector2(-14, 12), Vector2(12, -22), Vector2(-24, 6)
	]
	for offset in corrupt_offsets:
		var p: Vector2 = c + offset
		var y := sample_height(p.x, p.y)
		_model(root, GRAVE + "gravestone-bevel.glb", Vector3(p.x, y, p.y), offset.x * 3.0, Vector3(2.2, 2.2, 2.2))
	_model(root, GRAVE + "fire-basket.glb", Vector3(c.x - 8, sample_height(c.x - 8, c.y), c.y), 0.0, Vector3(2.2, 2.2, 2.2))
	_model(root, GRAVE + "fire-basket.glb", Vector3(c.x + 8, sample_height(c.x + 8, c.y), c.y), 0.0, Vector3(2.2, 2.2, 2.2))
	_model(root, GRAVE + "coffin.glb", Vector3(c.x - 4, sample_height(c.x - 4, c.y + 10), c.y + 10), 20.0, Vector3(2.0, 2.0, 2.0))
	_model(root, GRAVE + "coffin-old.glb", Vector3(c.x + 6, sample_height(c.x + 6, c.y - 8), c.y - 8), -35.0, Vector3(2.0, 2.0, 2.0))
	_model(root, GRAVE + "column-large.glb", Vector3(c.x - 16, sample_height(c.x - 16, c.y - 5), c.y - 5), 0.0, Vector3(2.4, 2.8, 2.4))
	_model(root, GRAVE + "column-large.glb", Vector3(c.x + 16, sample_height(c.x + 16, c.y - 5), c.y - 5), 0.0, Vector3(2.4, 2.8, 2.4))
	_model(root, CAVE + "template-wall.glb", Vector3(c.x, sample_height(c.x, c.y - 25), c.y - 25), 0.0, Vector3(3.0, 2.8, 3.0))
	_model(root, DUNGEON + "gate.glb", Vector3(c.x, sample_height(c.x, c.y - 18), c.y - 18), 0.0, Vector3(2.8, 2.5, 2.5))
	_model(root, NATURE + "tree_simple_dark.glb", Vector3(c.x - 12, sample_height(c.x - 12, c.y + 8), c.y + 8), 15.0, Vector3(2.2, 2.2, 2.2))
	_model(root, NATURE + "tree_default_dark.glb", Vector3(c.x + 14, sample_height(c.x + 14, c.y + 4), c.y + 4), -20.0, Vector3(2.2, 2.2, 2.2))
	_model(root, MINI_DUNGEON + "banner.glb", Vector3(c.x - 3, sample_height(c.x - 3, c.y - 12), c.y - 12), 0.0, Vector3(2.2, 2.2, 2.2))
	_model(root, MINI_DUNGEON + "banner.glb", Vector3(c.x + 3, sample_height(c.x + 3, c.y - 12), c.y - 12), 0.0, Vector3(2.2, 2.2, 2.2))


func _build_demon_castle() -> void:
	var root := _chunk_content(&"demon_castle")
	var gate := Vector2(0, -430)
	var y := sample_height(gate.x, gate.y)
	_model(root, CAVE + "gate-rock.glb", Vector3(0, y, -430), 180.0, Vector3(4.2, 3.6, 3.4))
	_model(root, DUNGEON + "gate.glb", Vector3(0, y + 0.2, -438), 0.0, Vector3(3.4, 3.0, 3.0))
	_model(root, CASTLE + "gate.glb", Vector3(0, y + 0.1, -434), 0.0, Vector3(2.8, 2.6, 2.6))
	_model(root, CASTLE + "metal-gate.glb", Vector3(0, y + 0.15, -436), 0.0, Vector3(2.6, 2.4, 2.4))
	# Twin towers
	_model(root, CASTLE + "tower-square-base.glb", Vector3(-16, sample_height(-16, -445), -445), 0.0, Vector3(2.4, 2.6, 2.4))
	_model(root, CASTLE + "tower-square-mid.glb", Vector3(-16, sample_height(-16, -445) + 4.5, -445), 0.0, Vector3(2.4, 2.6, 2.4))
	_model(root, CASTLE + "tower-square-roof.glb", Vector3(-16, sample_height(-16, -445) + 9.0, -445), 0.0, Vector3(2.4, 2.6, 2.4))
	_model(root, CASTLE + "tower-square-base.glb", Vector3(16, sample_height(16, -445), -445), 0.0, Vector3(2.4, 2.6, 2.4))
	_model(root, CASTLE + "tower-square-mid.glb", Vector3(16, sample_height(16, -445) + 4.5, -445), 0.0, Vector3(2.4, 2.6, 2.4))
	_model(root, CASTLE + "tower-square-roof.glb", Vector3(16, sample_height(16, -445) + 9.0, -445), 0.0, Vector3(2.4, 2.6, 2.4))
	# Walls
	_model(root, CASTLE + "wall.glb", Vector3(-8, sample_height(-8, -448), -448), 0.0, Vector3(2.5, 2.4, 2.5))
	_model(root, CASTLE + "wall.glb", Vector3(8, sample_height(8, -448), -448), 0.0, Vector3(2.5, 2.4, 2.5))
	_model(root, CASTLE + "wall-corner.glb", Vector3(-22, sample_height(-22, -455), -455), 0.0, Vector3(2.3, 2.3, 2.3))
	_model(root, CASTLE + "wall-corner.glb", Vector3(22, sample_height(22, -455), -455), 90.0, Vector3(2.3, 2.3, 2.3))
	_model(root, CASTLE + "flag.glb", Vector3(-10, sample_height(-10, -442) + 6.0, -442), 0.0, Vector3(2.2, 2.2, 2.2))
	_model(root, CASTLE + "flag.glb", Vector3(10, sample_height(10, -442) + 6.0, -442), 0.0, Vector3(2.2, 2.2, 2.2))
	_model(root, CASTLE + "stairs-stone.glb", Vector3(0, sample_height(0, -442), -442), 0.0, Vector3(2.4, 2.2, 2.4))
	_model(root, GRAVE + "column-large.glb", Vector3(-14, sample_height(-14, -445), -445), 0.0, Vector3(2.6, 3.0, 2.6))
	_model(root, GRAVE + "column-large.glb", Vector3(14, sample_height(14, -445), -445), 0.0, Vector3(2.6, 3.0, 2.6))
	_model(root, CAVE + "template-floor.glb", Vector3(0, sample_height(0, -450), -450), 0.0, Vector3(4.0, 2.0, 4.0))
	_model(root, DUNGEON + "template-floor-big.glb", Vector3(0, sample_height(0, -458), -458), 0.0, Vector3(3.2, 2.0, 3.2))
	_model(root, GRAVE + "fire-basket.glb", Vector3(-8, sample_height(-8, -425), -425), 0.0, Vector3(2.2, 2.2, 2.2))
	_model(root, GRAVE + "fire-basket.glb", Vector3(8, sample_height(8, -425), -425), 0.0, Vector3(2.2, 2.2, 2.2))
	_model(root, MINI_DUNGEON + "banner.glb", Vector3(-5, sample_height(-5, -440), -440), 0.0, Vector3(2.4, 2.4, 2.4))
	_model(root, MINI_DUNGEON + "banner.glb", Vector3(5, sample_height(5, -440), -440), 0.0, Vector3(2.4, 2.4, 2.4))
	_model(root, CASTLE + "siege-ram.glb", Vector3(-28, sample_height(-28, -435), -435), 90.0, Vector3(2.0, 2.0, 2.0))


func _build_landmarks() -> void:
	for landmark in OpenWorldLayout.LANDMARKS:
		var p: Vector2 = landmark["pos"]
		var y := sample_height(p.x, p.y)
		var kind: String = landmark["kind"]
		var parent := _chunk_content(OpenWorldLayout.region_at(p).get("id", &"forest"))
		match kind:
			"tower":
				_model(parent, CASTLE + "tower-square-base.glb", Vector3(p.x, y, p.y), 0.0, Vector3(2.2, 2.4, 2.2))
				_model(parent, CASTLE + "tower-square-mid.glb", Vector3(p.x, y + 4.2, p.y), 0.0, Vector3(2.2, 2.4, 2.2))
				_model(parent, TOWN + "lantern.glb", Vector3(p.x, y + 8.0, p.y), 0.0, Vector3(2, 2, 2))
			"oak":
				_model(parent, NATURE + "tree_oak.glb", Vector3(p.x, y, p.y), 25.0, Vector3(3.2, 3.4, 3.2))
			"idol":
				_model(parent, GRAVE + "column-large.glb", Vector3(p.x, y, p.y), 0.0, Vector3(2.0, 2.8, 2.0))
				_model(parent, GRAVE + "detail-chalice.glb", Vector3(p.x, y + 4.5, p.y), 0.0, Vector3(2.0, 2.0, 2.0))
			"obelisk":
				_model(parent, GRAVE + "column-large.glb", Vector3(p.x, y, p.y), 45.0, Vector3(2.4, 3.4, 2.4))
			"spire":
				_model(parent, CASTLE + "tower-hexagon-base.glb", Vector3(p.x, y, p.y), 0.0, Vector3(2.4, 2.8, 2.4))
				_model(parent, CASTLE + "tower-hexagon-roof.glb", Vector3(p.x, y + 5.0, p.y), 0.0, Vector3(2.4, 2.8, 2.4))
			_:
				pass


func _label_regions() -> void:
	for region in OpenWorldLayout.REGIONS:
		var c: Vector2 = region["center"]
		var y := sample_height(c.x, c.y) + 6.0
		var parent := _chunk_content(region["id"])
		var label := Label3D.new()
		label.text = String(region["name"]).to_upper()
		label.font_size = 48
		label.pixel_size = 0.03
		label.position = Vector3(c.x, y, c.y)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.modulate = Color(0.92, 0.88, 0.72, 0.85)
		parent.add_child(label)


func _distance_to_polylines(point: Vector2, paths: Array) -> float:
	var best := INF
	for path in paths:
		best = minf(best, _distance_to_polyline(point, path as Array[Vector2]))
	return best


func _distance_to_polyline(point: Vector2, path: Array[Vector2]) -> float:
	var best := INF
	for i in path.size() - 1:
		best = minf(best, _distance_point_segment(point, path[i], path[i + 1]))
	return best


func _distance_point_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var len_sq := ab.length_squared()
	if len_sq < 0.0001:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / len_sq, 0.0, 1.0)
	return p.distance_to(a + ab * t)


func _place_fantasy_floor(parent: Node, origin: Vector3, size: Vector2, material_path: String) -> void:
	var floor_mesh := FantasyMaterials.make_textured_plane(material_path, size, 0.0)
	if floor_mesh == null:
		return
	floor_mesh.position = origin
	parent.add_child(floor_mesh)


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


func _load_scene(path: String) -> PackedScene:
	if _scene_cache.has(path):
		return _scene_cache[path] as PackedScene
	if not ResourceLoader.exists(path):
		push_warning("OpenWorldBuilder missing asset: %s" % path)
		return null
	var packed := load(path) as PackedScene
	_scene_cache[path] = packed
	return packed
