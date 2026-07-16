extends Node3D
## Sword trail / swing spark attached under SwordWeapon. Presentation only.

const _Factory := preload("res://scripts/vfx/vfx_factory.gd")
const _Ids := preload("res://scripts/vfx/vfx_ids.gd")

var _particles: GPUParticles3D
var _sword: SwordWeapon
var _was_swinging: bool = false


func _ready() -> void:
	position = Vector3(0.0, 0.55, 0.0)
	_sword = get_parent() as SwordWeapon
	_particles = _Factory.build(_Ids.SWORD_SWING).get("particles") as GPUParticles3D
	if _particles == null:
		return
	_particles.one_shot = false
	_particles.emitting = false
	_particles.amount = 18
	_particles.lifetime = 0.22
	_particles.local_coords = true
	_particles.trail_enabled = true
	_particles.trail_lifetime = 0.18
	add_child(_particles)
	var mat := _particles.process_material as ParticleProcessMaterial
	if mat != null:
		mat.direction = Vector3(0, 1, -0.2)
		mat.spread = 12.0
		mat.initial_velocity_min = 0.4
		mat.initial_velocity_max = 1.6
		mat.gravity = Vector3.ZERO


func _process(_delta: float) -> void:
	if _sword == null or _particles == null:
		return
	var swinging := _sword.is_swinging()
	_particles.emitting = swinging
	if swinging and not _was_swinging:
		_particles.restart()
	_was_swinging = swinging
