class_name VfxFactory
extends RefCounted
## Builds configured GPUParticles3D for each VFX id (no unique scenes required).


static func build(effect_id: StringName) -> Dictionary:
	## Returns { "particles": GPUParticles3D, "lifetime": float, "color": Color }
	match String(effect_id):
		"hit_sparks":
			return _burst(28, 0.45, Color(1.0, 0.85, 0.35), 2.8, 0.06, true)
		"critical_hit":
			return _burst(48, 0.7, Color(1.0, 0.35, 0.15), 4.5, 0.1, true, Color(1.0, 0.6, 0.1))
		"enemy_death":
			return _burst(36, 0.85, Color(0.75, 0.2, 0.15), 2.2, 0.12, false)
		"sword_swing":
			return _burst(14, 0.25, Color(0.85, 0.9, 1.0), 1.5, 0.04, true)
		"loot_glow":
			return _soft_aura(Color(0.95, 0.85, 0.35), 0.9)
		"rare_item_beam":
			return _beam(Color(0.45, 0.65, 1.0), 1.4)
		"chest_open":
			return _burst(40, 0.9, Color(0.95, 0.8, 0.35), 3.0, 0.1, true)
		"level_up":
			return _ring_burst(Color(0.45, 0.85, 1.0), 1.2)
		"quest_complete":
			return _ring_burst(Color(0.95, 0.8, 0.25), 1.1)
		"boss_spawn":
			return _ring_burst(Color(0.85, 0.25, 0.95), 1.6)
		"boss_death":
			return _burst(70, 1.4, Color(1.0, 0.4, 0.15), 5.0, 0.16, true, Color(1.0, 0.2, 0.05))
		"boss_phase":
			return _ring_burst(Color(1.0, 0.35, 0.2), 1.3)
		"dust":
			return _ambient(18, Color(0.72, 0.68, 0.55, 0.45), 4.0, 0.8)
		"fire":
			return _fire()
		"ambient":
			return _ambient(12, Color(0.7, 0.85, 1.0, 0.35), 6.0, 1.2)
		"fog_puff":
			return _ambient(10, Color(0.65, 0.7, 0.75, 0.3), 5.0, 1.6)
		_:
			return _burst(16, 0.5, Color.WHITE, 2.0, 0.08, false)


static func _burst(
	amount: int,
	lifetime: float,
	color: Color,
	impulse: float,
	scale_max: float,
	sparks: bool,
	emission: Color = Color(0, 0, 0, 0)
) -> Dictionary:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = lifetime
	p.one_shot = true
	p.explosiveness = 0.92
	p.randomness = 0.4
	p.visibility_aabb = AABB(Vector3(-4, -2, -4), Vector3(8, 8, 8))
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0, 1, 0)
	mat.spread = 180.0 if not sparks else 55.0
	mat.initial_velocity_min = impulse * 0.45
	mat.initial_velocity_max = impulse
	mat.gravity = Vector3(0, -2.5 if sparks else -1.2, 0)
	mat.scale_min = scale_max * 0.35
	mat.scale_max = scale_max
	mat.color = color
	if emission.a > 0.0:
		mat.color = color
	p.process_material = mat
	p.draw_pass_1 = _sphere_mesh(color, emission)
	return {"particles": p, "lifetime": lifetime + 0.2, "color": color}


static func _soft_aura(color: Color, lifetime: float) -> Dictionary:
	var p := GPUParticles3D.new()
	p.amount = 16
	p.lifetime = lifetime
	p.one_shot = false
	p.emitting = true
	p.visibility_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 4, 4))
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	mat.emission_sphere_radius = 0.35
	mat.direction = Vector3(0, 1, 0)
	mat.spread = 30.0
	mat.initial_velocity_min = 0.15
	mat.initial_velocity_max = 0.45
	mat.gravity = Vector3(0, 0.4, 0)
	mat.scale_min = 0.08
	mat.scale_max = 0.18
	mat.color = color
	p.process_material = mat
	p.draw_pass_1 = _sphere_mesh(color, color)
	return {"particles": p, "lifetime": lifetime, "color": color}


static func _beam(color: Color, lifetime: float) -> Dictionary:
	var p := GPUParticles3D.new()
	p.amount = 40
	p.lifetime = lifetime
	p.one_shot = true
	p.explosiveness = 0.05
	p.visibility_aabb = AABB(Vector3(-1, -1, -1), Vector3(2, 10, 2))
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0, 1, 0)
	mat.spread = 4.0
	mat.initial_velocity_min = 3.5
	mat.initial_velocity_max = 6.0
	mat.gravity = Vector3.ZERO
	mat.scale_min = 0.06
	mat.scale_max = 0.14
	mat.color = color
	p.process_material = mat
	p.draw_pass_1 = _sphere_mesh(color, color)
	return {"particles": p, "lifetime": lifetime + 0.3, "color": color}


static func _ring_burst(color: Color, lifetime: float) -> Dictionary:
	var p := GPUParticles3D.new()
	p.amount = 55
	p.lifetime = lifetime
	p.one_shot = true
	p.explosiveness = 0.95
	p.visibility_aabb = AABB(Vector3(-6, -2, -6), Vector3(12, 10, 12))
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0, 1, 0)
	mat.spread = 15.0
	mat.initial_velocity_min = 2.0
	mat.initial_velocity_max = 5.5
	mat.gravity = Vector3(0, 1.5, 0)
	mat.scale_min = 0.08
	mat.scale_max = 0.2
	mat.color = color
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	mat.emission_ring_radius = 0.6
	mat.emission_ring_height = 0.05
	mat.emission_ring_inner_radius = 0.4
	p.process_material = mat
	p.draw_pass_1 = _sphere_mesh(color, color)
	return {"particles": p, "lifetime": lifetime + 0.35, "color": color}


static func _ambient(amount: int, color: Color, lifetime: float, radius: float) -> Dictionary:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = lifetime
	p.one_shot = false
	p.emitting = true
	p.visibility_aabb = AABB(Vector3(-radius * 2, -2, -radius * 2), Vector3(radius * 4, 8, radius * 4))
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(radius, 1.0, radius)
	mat.direction = Vector3(0.2, 0.6, 0.1)
	mat.spread = 40.0
	mat.initial_velocity_min = 0.05
	mat.initial_velocity_max = 0.25
	mat.gravity = Vector3(0, 0.05, 0)
	mat.scale_min = 0.04
	mat.scale_max = 0.12
	mat.color = color
	p.process_material = mat
	p.draw_pass_1 = _sphere_mesh(color, Color(color.r, color.g, color.b, 0.2))
	return {"particles": p, "lifetime": lifetime, "color": color}


static func _fire() -> Dictionary:
	var p := GPUParticles3D.new()
	p.amount = 28
	p.lifetime = 0.7
	p.one_shot = false
	p.emitting = true
	p.visibility_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 6, 4))
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0, 1, 0)
	mat.spread = 18.0
	mat.initial_velocity_min = 0.8
	mat.initial_velocity_max = 1.8
	mat.gravity = Vector3(0, 1.2, 0)
	mat.scale_min = 0.08
	mat.scale_max = 0.2
	mat.color = Color(1.0, 0.55, 0.15, 0.9)
	p.process_material = mat
	p.draw_pass_1 = _sphere_mesh(Color(1.0, 0.45, 0.1), Color(1.0, 0.35, 0.05))
	return {"particles": p, "lifetime": 0.7, "color": Color(1.0, 0.45, 0.1)}


static func _sphere_mesh(albedo: Color, emission: Color = Color(0, 0, 0, 0)) -> Mesh:
	var mesh := SphereMesh.new()
	mesh.radius = 0.08
	mesh.height = 0.16
	mesh.radial_segments = 8
	mesh.rings = 4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = albedo
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	if emission.a > 0.01 or emission.r + emission.g + emission.b > 0.01:
		mat.emission_enabled = true
		mat.emission = Color(emission.r, emission.g, emission.b)
		mat.emission_energy_multiplier = 2.2
	mesh.material = mat
	return mesh
