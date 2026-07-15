class_name OpenWorldLayout
extends RefCounted
## Hand-authored open-world layout constants (no procedural generation).
## Feel of scale comes from winding routes, occlusion, and vertical layers.

## Terrain grid (finite authored island).
const CELL_SIZE: float = 4.0
const GRID_WIDTH: int = 96
const GRID_DEPTH: int = 140
const ORIGIN := Vector3(-192.0, 0.0, -480.0)

## Region centers (x, z) and half-extents for zones / biomes.
const REGION_VILLAGE := {"id": &"village", "center": Vector2(0, 48), "half": Vector2(36, 28), "name": "Village"}
const REGION_FOREST := {"id": &"forest", "center": Vector2(0, -70), "half": Vector2(90, 70), "name": "Great Forest"}
const REGION_CAVE := {"id": &"cave", "center": Vector2(140, -90), "half": Vector2(48, 46), "name": "Cave Region"}
const REGION_RUINS := {"id": &"ruins", "center": Vector2(0, -210), "half": Vector2(56, 50), "name": "Ruined Kingdom"}
const REGION_SWAMP := {"id": &"swamp", "center": Vector2(-150, -200), "half": Vector2(52, 52), "name": "Swamp"}
const REGION_CORRUPTED := {"id": &"corrupted", "center": Vector2(10, -330), "half": Vector2(70, 55), "name": "Corrupted Lands"}
const REGION_CASTLE := {"id": &"demon_castle", "center": Vector2(0, -440), "half": Vector2(46, 40), "name": "Demon Castle"}

const REGIONS := [
	REGION_VILLAGE,
	REGION_FOREST,
	REGION_CAVE,
	REGION_RUINS,
	REGION_SWAMP,
	REGION_CORRUPTED,
	REGION_CASTLE,
]

## Authored height keys: Vector3(world_x, height, world_z).
const HEIGHT_KEYS: Array[Vector3] = [
	# Village plateau
	Vector3(0, 2.2, 55),
	Vector3(-25, 2.0, 40),
	Vector3(25, 2.0, 40),
	Vector3(0, 2.4, 20),
	# Great Forest hills / hollows
	Vector3(-40, 5.5, -20),
	Vector3(35, 6.5, -40),
	Vector3(0, 1.8, -60),
	Vector3(-55, 4.0, -90),
	Vector3(50, 7.0, -100),
	Vector3(0, 2.5, -130),
	Vector3(-20, 8.0, -150),
	Vector3(20, 3.0, -160),
	# Cave ridge
	Vector3(120, 9.0, -60),
	Vector3(145, 11.0, -90),
	Vector3(160, 8.5, -120),
	Vector3(110, 6.0, -110),
	# Ruined kingdom terrace
	Vector3(0, 4.5, -200),
	Vector3(-30, 5.0, -220),
	Vector3(30, 5.5, -230),
	Vector3(0, 3.8, -250),
	# Swamp basin (low)
	Vector3(-140, 0.4, -180),
	Vector3(-160, 0.2, -210),
	Vector3(-130, 0.6, -230),
	# Corrupted wastes
	Vector3(0, 3.0, -300),
	Vector3(-40, 4.5, -330),
	Vector3(45, 5.0, -340),
	Vector3(10, 2.5, -370),
	# Demon castle ascent
	Vector3(0, 8.0, -410),
	Vector3(-25, 12.0, -430),
	Vector3(25, 12.5, -435),
	Vector3(0, 16.0, -455),
	# Outer rim cliffs (containment, not infinite)
	Vector3(-180, 14.0, 40),
	Vector3(180, 14.0, 40),
	Vector3(-180, 16.0, -240),
	Vector3(180, 15.0, -240),
	Vector3(-180, 18.0, -460),
	Vector3(180, 18.0, -460),
	Vector3(0, 20.0, -490),
	Vector3(0, 10.0, 70),
]

## Main road polyline (winding south → north). Each point: Vector2(x, z).
const ROAD_PATH: Array[Vector2] = [
	Vector2(0, 52),
	Vector2(0, 20),
	Vector2(-8, -10),
	Vector2(12, -40),
	Vector2(-10, -70),
	Vector2(8, -100),
	Vector2(0, -130),
	Vector2(-6, -165),
	Vector2(0, -195),
	Vector2(4, -240),
	Vector2(-8, -280),
	Vector2(6, -320),
	Vector2(0, -360),
	Vector2(0, -400),
	Vector2(0, -440),
]

## Spur road to cave region.
const ROAD_CAVE_SPUR: Array[Vector2] = [
	Vector2(8, -100),
	Vector2(50, -95),
	Vector2(100, -90),
	Vector2(140, -88),
]

## Spur path into swamp.
const ROAD_SWAMP_SPUR: Array[Vector2] = [
	Vector2(0, -210),
	Vector2(-40, -205),
	Vector2(-90, -200),
	Vector2(-140, -198),
]

## River polyline (forces bridge crossing).
const RIVER_PATH: Array[Vector2] = [
	Vector2(-190, -155),
	Vector2(-120, -160),
	Vector2(-60, -168),
	Vector2(0, -172),
	Vector2(60, -168),
	Vector2(120, -160),
	Vector2(190, -150),
]

## Bridge center on the main road river crossing.
const BRIDGE_CENTER := Vector3(0, 3.2, -172)

## Landmark positions (x, z) with type tags used by the builder.
const LANDMARKS := [
	{"id": "village_fountain", "pos": Vector2(0, 42), "kind": "village"},
	{"id": "watchtower_hill", "pos": Vector2(-48, -35), "kind": "tower"},
	{"id": "ancient_oak", "pos": Vector2(55, -85), "kind": "oak"},
	{"id": "cave_mouth", "pos": Vector2(148, -95), "kind": "cave"},
	{"id": "ruined_spire", "pos": Vector2(0, -225), "kind": "spire"},
	{"id": "swamp_idol", "pos": Vector2(-155, -205), "kind": "idol"},
	{"id": "corruption_obelisk", "pos": Vector2(15, -335), "kind": "obelisk"},
	{"id": "demon_gate", "pos": Vector2(0, -430), "kind": "gate"},
]

## Authored tree clusters: center + radius + count (placed on a fixed ring pattern).
const TREE_CLUSTERS := [
	{"center": Vector2(-30, -30), "radius": 28.0, "count": 14},
	{"center": Vector2(40, -55), "radius": 32.0, "count": 16},
	{"center": Vector2(-50, -100), "radius": 30.0, "count": 14},
	{"center": Vector2(35, -120), "radius": 26.0, "count": 12},
	{"center": Vector2(-25, -145), "radius": 22.0, "count": 10},
	{"center": Vector2(70, -70), "radius": 18.0, "count": 8},
]


static func world_size() -> Vector2:
	return Vector2(float(GRID_WIDTH) * CELL_SIZE, float(GRID_DEPTH) * CELL_SIZE)


static func grid_to_world(xi: int, zi: int) -> Vector2:
	return Vector2(ORIGIN.x + float(xi) * CELL_SIZE, ORIGIN.z + float(zi) * CELL_SIZE)


static func region_at(xz: Vector2) -> Dictionary:
	var best: Dictionary = {}
	var best_score := INF
	for region in REGIONS:
		var c: Vector2 = region["center"]
		var half: Vector2 = region["half"]
		var dx := absf(xz.x - c.x) / maxf(half.x, 0.01)
		var dz := absf(xz.y - c.y) / maxf(half.y, 0.01)
		var score := maxf(dx, dz)
		if score < best_score:
			best_score = score
			best = region
	return best
