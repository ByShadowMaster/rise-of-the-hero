class_name OpenWorldStreamer
extends Node
## Distance-based chunk activation. Disabled by default; all chunks stay loaded.
## Enable later for true streaming without changing world authorship.

@export var enabled: bool = false
@export var load_radius: float = 180.0
@export var unload_radius: float = 220.0
@export var update_interval: float = 0.5

var _chunks: Array[WorldChunk] = []
var _player: Node3D
var _timer: float = 0.0


func _ready() -> void:
	set_process(true)
	call_deferred("_collect_chunks")
	EventBus.player_spawned.connect(_on_player_spawned)


func register_chunk(chunk: WorldChunk) -> void:
	if chunk != null and not _chunks.has(chunk):
		_chunks.append(chunk)


func _collect_chunks() -> void:
	_chunks.clear()
	for node in get_tree().get_nodes_in_group("world_chunk"):
		if node is WorldChunk:
			_chunks.append(node as WorldChunk)
	_find_player()
	_update_streaming(true)


func _on_player_spawned(player: Node) -> void:
	if player is Node3D:
		_player = player as Node3D
		_update_streaming(true)


func _find_player() -> void:
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty() and players[0] is Node3D:
		_player = players[0] as Node3D


func _process(delta: float) -> void:
	if not enabled:
		return
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = update_interval
	_update_streaming(false)


func _update_streaming(force: bool) -> void:
	if _player == null or not is_instance_valid(_player):
		_find_player()
	if _player == null:
		return
	if not enabled:
		for chunk in _chunks:
			if chunk != null:
				chunk.set_streamed_in(true)
		return
	var player_pos := _player.global_position
	for chunk in _chunks:
		if chunk == null or not is_instance_valid(chunk):
			continue
		if chunk.always_loaded:
			chunk.set_streamed_in(true)
			continue
		var bounds := chunk.get_world_bounds()
		var closest := _closest_point_on_aabb(bounds, player_pos)
		var dist := player_pos.distance_to(closest)
		if chunk.is_streamed_in:
			if dist > unload_radius or force and dist > load_radius:
				if dist > unload_radius:
					chunk.set_streamed_in(false)
		else:
			if dist <= load_radius:
				chunk.set_streamed_in(true)


func _closest_point_on_aabb(bounds: AABB, point: Vector3) -> Vector3:
	return Vector3(
		clampf(point.x, bounds.position.x, bounds.position.x + bounds.size.x),
		clampf(point.y, bounds.position.y, bounds.position.y + bounds.size.y),
		clampf(point.z, bounds.position.z, bounds.position.z + bounds.size.z)
	)
