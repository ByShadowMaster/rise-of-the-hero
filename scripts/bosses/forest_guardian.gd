class_name ForestGuardian
extends BossBase
## Arena boss with a unique tree-golem placeholder model.

@onready var model_root: Node3D = get_node_or_null("Model")


func _ready() -> void:
	super._ready()
	_apply_guardian_look()
	if boss_data != null and not boss_data.intro_text.is_empty():
		EventBus.notice.emit("◆ %s" % boss_data.intro_text)


func _apply_guardian_look() -> void:
	_base_color = Color(0.28, 0.42, 0.22)
	if model_root != null:
		_tint_model_recursive(model_root)
	elif mesh_instance != null:
		var material := StandardMaterial3D.new()
		material.albedo_color = _base_color
		material.roughness = 0.85
		mesh_instance.material_override = material


func _tint_model_recursive(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		var material := StandardMaterial3D.new()
		var name_lower: String = String(mesh_node.name).to_lower()
		if "stone" in name_lower or "antler" in name_lower:
			material.albedo_color = Color(0.45, 0.42, 0.38)
			material.roughness = 0.95
		elif "eye" in name_lower:
			material.albedo_color = Color(0.85, 0.2, 0.1)
			material.emission_enabled = true
			material.emission = Color(0.7, 0.1, 0.05)
			material.emission_energy_multiplier = 1.4
		elif "leaf" in name_lower or "moss" in name_lower:
			material.albedo_color = Color(0.22, 0.55, 0.2)
			material.roughness = 0.7
		else:
			material.albedo_color = _base_color
			material.roughness = 0.88
		mesh_node.material_override = material
	for child in node.get_children():
		_tint_model_recursive(child)


func _flash_hit() -> void:
	if model_root != null:
		_flash_model_root(Color(1.0, 0.25, 0.2))
		return
	super._flash_hit()


func _flash_attack_color(color: Color) -> void:
	if model_root != null:
		_flash_model_root(color)
		return
	super._flash_attack_color(color)


func _flash_model_root(flash_color: Color) -> void:
	if _flash_tween != null:
		_flash_tween.kill()
	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(model_root, meshes)
	for mesh_node in meshes:
		var material := mesh_node.material_override as StandardMaterial3D
		if material == null:
			continue
		material.albedo_color = flash_color
	_flash_tween = create_tween()
	_flash_tween.tween_callback(_apply_guardian_look).set_delay(0.18)


func _collect_meshes(node: Node, out: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		out.append(node as MeshInstance3D)
	for child in node.get_children():
		_collect_meshes(child, out)
