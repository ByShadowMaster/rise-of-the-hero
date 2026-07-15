class_name SwordWeapon
extends Node3D
## First-person sword mesh with a swing animation driven by PlayerCombat.

signal swing_completed

@export var rest_rotation_degrees: Vector3 = Vector3(10.0, 35.0, 15.0)
@export var swing_rotation_degrees: Vector3 = Vector3(-25.0, -50.0, -90.0)
@export var swing_duration: float = 0.18
@export var return_duration: float = 0.22

var _tween: Tween
var _is_swinging: bool = false


func _ready() -> void:
	rotation_degrees = rest_rotation_degrees


func play_swing() -> void:
	if _tween != null:
		_tween.kill()
	_is_swinging = true
	_tween = create_tween()
	_tween.set_trans(Tween.TRANS_QUAD)
	_tween.set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "rotation_degrees", swing_rotation_degrees, swing_duration)
	_tween.tween_property(self, "rotation_degrees", rest_rotation_degrees, return_duration).set_ease(Tween.EASE_IN)
	_tween.finished.connect(_on_swing_finished, CONNECT_ONE_SHOT)


func is_swinging() -> bool:
	return _is_swinging


func _on_swing_finished() -> void:
	_is_swinging = false
	rotation_degrees = rest_rotation_degrees
	swing_completed.emit()
