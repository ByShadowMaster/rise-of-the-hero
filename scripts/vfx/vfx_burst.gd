class_name VfxBurst
extends Node3D
## One-shot GPU particle burst that frees itself when finished.


@export var auto_free: bool = true

var _particles: GPUParticles3D
var _lifetime: float = 1.0


func setup(particles: GPUParticles3D, lifetime: float = 1.0) -> void:
	_particles = particles
	_lifetime = lifetime
	if _particles.get_parent() != self:
		add_child(_particles)
	_particles.one_shot = true
	_particles.emitting = true
	if auto_free:
		get_tree().create_timer(_lifetime + 0.35).timeout.connect(queue_free, CONNECT_ONE_SHOT)


func restart() -> void:
	if _particles != null:
		_particles.restart()
		_particles.emitting = true
