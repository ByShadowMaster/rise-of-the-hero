extends Node
## Visual-only chest: Mini Dungeon chest mesh over graybox boxes.


const CHEST := "res://assets/kenney_mini-dungeon/Models/GLB format/chest.glb"


func _ready() -> void:
	var host := get_parent()
	if host == null:
		return
	for child_name in ["Body", "LidPivot"]:
		var n := host.get_node_or_null(child_name)
		if n is Node3D:
			(n as Node3D).visible = false
	# Keep LidPivot in tree for open animation; hide its meshes only.
	var lid := host.get_node_or_null("LidPivot")
	if lid != null:
		lid.visible = true
		for c in lid.get_children():
			if c is GeometryInstance3D:
				(c as GeometryInstance3D).visible = false
			elif c is Node3D:
				for gc in c.get_children():
					if gc is GeometryInstance3D:
						(gc as GeometryInstance3D).visible = false
	var body := host.get_node_or_null("Body")
	if body is Node3D:
		(body as Node3D).visible = false
	VisualModel.attach(host, CHEST, Vector3(0.0, 0.0, 0.0), 0.0, Vector3(1.8, 1.8, 1.8), PackedStringArray([]))
