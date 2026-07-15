class_name WorldChunk
extends Node3D
## Named world parcel with bounds. Ready for distance-based streaming.

signal streamed_in
signal streamed_out

@export var chunk_id: StringName = &""
@export var display_name: String = ""
## World-space AABB used by OpenWorldStreamer (position is the AABB center).
@export var bounds_size: Vector3 = Vector3(80, 40, 80)
@export var always_loaded: bool = false

var is_streamed_in: bool = true
var _content: Node3D


func _ready() -> void:
	add_to_group("world_chunk")
	_content = get_node_or_null("Content") as Node3D
	if _content == null:
		_content = Node3D.new()
		_content.name = "Content"
		add_child(_content)


func get_content_root() -> Node3D:
	if _content == null:
		_ready()
	return _content


func get_world_bounds() -> AABB:
	var half := bounds_size * 0.5
	return AABB(global_position - half, bounds_size)


func set_streamed_in(active: bool) -> void:
	if always_loaded:
		active = true
	if is_streamed_in == active:
		return
	is_streamed_in = active
	visible = active
	var mode := Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
	process_mode = mode
	if _content != null:
		_content.process_mode = mode
	if active:
		streamed_in.emit()
	else:
		streamed_out.emit()
