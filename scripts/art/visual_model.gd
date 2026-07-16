class_name VisualModel
extends RefCounted
## Helpers to attach imported GLB/GLTF visuals without touching gameplay nodes.


static func attach(
	parent: Node,
	path: String,
	local_pos: Vector3 = Vector3.ZERO,
	rot_y_deg: float = 0.0,
	model_scale: Vector3 = Vector3.ONE,
	hide_named: PackedStringArray = PackedStringArray(["MeshInstance3D", "Body", "Lid", "BandFront", "LidBand"])
) -> Node3D:
	if parent == null or path.is_empty():
		return null
	if not ResourceLoader.exists(path):
		push_warning("VisualModel missing asset: %s" % path)
		return null
	var packed := load(path) as PackedScene
	if packed == null:
		push_warning("VisualModel failed to load: %s" % path)
		return null
	for child_name in hide_named:
		var existing := parent.get_node_or_null(NodePath(child_name))
		if existing is CanvasItem:
			(existing as CanvasItem).visible = false
		elif existing is Node3D:
			(existing as Node3D).visible = false
		elif existing is GeometryInstance3D:
			(existing as GeometryInstance3D).visible = false
	var node := packed.instantiate()
	parent.add_child(node)
	if node is Node3D:
		var n3 := node as Node3D
		n3.name = "ArtModel"
		n3.position = local_pos
		n3.rotation_degrees.y = rot_y_deg
		n3.scale = model_scale
		return n3
	return null


static func hide_placeholder_meshes(parent: Node, names: PackedStringArray = PackedStringArray(["MeshInstance3D"])) -> void:
	if parent == null:
		return
	for child_name in names:
		var existing := parent.get_node_or_null(NodePath(child_name))
		if existing is GeometryInstance3D:
			(existing as GeometryInstance3D).visible = false
		elif existing is Node3D:
			(existing as Node3D).visible = false
