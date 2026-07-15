class_name StoryBoss
extends BossBase
## Tintable story guardian/boss using BossData body_color + intro text.


func _ready() -> void:
	super._ready()
	_apply_story_look()
	if boss_data != null and not boss_data.intro_text.is_empty():
		EventBus.notice.emit("◆ %s" % boss_data.intro_text)


func _apply_story_look() -> void:
	if boss_data != null:
		_base_color = boss_data.body_color
	if mesh_instance == null:
		return
	var material := StandardMaterial3D.new()
	material.albedo_color = _base_color
	material.roughness = 0.72
	if boss_data != null and String(boss_data.id).contains("demon"):
		material.emission_enabled = true
		material.emission = _base_color * 0.45
		material.emission_energy_multiplier = 0.8
	mesh_instance.material_override = material
	mesh_instance.visible = true
	mesh_instance.scale = Vector3(1.35, 1.35, 1.35)

