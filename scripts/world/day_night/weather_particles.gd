extends RefCounted
## Builds looping weather particle systems (rain / fog / storm spray).


static func make_rain(amount: int, stormy: bool = false) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "WeatherRain"
	p.amount = maxi(amount, 8)
	p.lifetime = 0.85 if stormy else 1.1
	p.one_shot = false
	p.emitting = false
	p.visibility_aabb = AABB(Vector3(-20, -8, -20), Vector3(40, 30, 40))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(12.0, 0.2, 12.0)
	mat.direction = Vector3(0.12 if stormy else 0.04, -1.0, 0.05)
	mat.spread = 4.0 if stormy else 2.5
	mat.initial_velocity_min = 10.0 if stormy else 7.0
	mat.initial_velocity_max = 16.0 if stormy else 11.0
	mat.gravity = Vector3(0, -2.0, 0)
	mat.scale_min = 0.02
	mat.scale_max = 0.05 if stormy else 0.04
	mat.color = Color(0.75, 0.82, 0.95, 0.7) if not stormy else Color(0.65, 0.72, 0.9, 0.85)
	p.process_material = mat
	p.draw_pass_1 = _streak_mesh(mat.color)
	return p


static func make_fog(amount: int) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "WeatherFog"
	p.amount = maxi(amount, 6)
	p.lifetime = 7.0
	p.one_shot = false
	p.emitting = false
	p.visibility_aabb = AABB(Vector3(-24, -4, -24), Vector3(48, 16, 48))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(14.0, 1.5, 14.0)
	mat.direction = Vector3(0.35, 0.05, 0.1)
	mat.spread = 25.0
	mat.initial_velocity_min = 0.05
	mat.initial_velocity_max = 0.25
	mat.gravity = Vector3(0, 0.02, 0)
	mat.scale_min = 0.8
	mat.scale_max = 2.2
	mat.color = Color(0.72, 0.76, 0.8, 0.22)
	p.process_material = mat
	p.draw_pass_1 = _soft_quad(mat.color)
	return p


static func make_mist_wind(amount: int) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "WeatherMist"
	p.amount = maxi(amount, 4)
	p.lifetime = 3.5
	p.one_shot = false
	p.emitting = false
	p.visibility_aabb = AABB(Vector3(-18, -2, -18), Vector3(36, 12, 36))
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(10.0, 2.0, 10.0)
	mat.direction = Vector3(1.0, 0.1, 0.2)
	mat.spread = 18.0
	mat.initial_velocity_min = 0.4
	mat.initial_velocity_max = 1.4
	mat.gravity = Vector3.ZERO
	mat.scale_min = 0.15
	mat.scale_max = 0.4
	mat.color = Color(0.8, 0.85, 0.9, 0.18)
	p.process_material = mat
	p.draw_pass_1 = _soft_quad(mat.color)
	return p


static func _streak_mesh(color: Color) -> Mesh:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.015, 0.22, 0.015)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mesh.material = mat
	return mesh


static func _soft_quad(color: Color) -> Mesh:
	var mesh := SphereMesh.new()
	mesh.radius = 0.55
	mesh.height = 1.1
	mesh.radial_segments = 8
	mesh.rings = 4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.disable_receive_shadows = true
	mesh.material = mat
	return mesh
