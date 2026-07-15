class_name WorldHealthBar
extends Node3D
## Billboard health bar shown above enemies.

@export var bar_width: float = 1.0
@export var bar_height: float = 0.12
@export var y_offset: float = 1.5

@onready var fill: MeshInstance3D = $Fill
@onready var label: Label3D = $Label

var _max_health: float = 100.0
var _current_health: float = 100.0


func _ready() -> void:
	if absf(position.y) < 0.001:
		position.y = y_offset
	_rebuild_meshes()
	_refresh()


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		look_at(global_position + camera.global_transform.basis.z, Vector3.UP)


func setup(max_hp: int, current_hp: int) -> void:
	_max_health = float(maxi(1, max_hp))
	_current_health = float(clampi(current_hp, 0, max_hp))
	_refresh()


func set_health(current_hp: int, max_hp: int) -> void:
	_max_health = float(maxi(1, max_hp))
	_current_health = float(clampi(current_hp, 0, max_hp))
	_refresh()


func _rebuild_meshes() -> void:
	var bg := $Background as MeshInstance3D
	if bg != null:
		var bg_mesh := BoxMesh.new()
		bg_mesh.size = Vector3(bar_width, bar_height, 0.02)
		bg.mesh = bg_mesh
		var bg_mat := StandardMaterial3D.new()
		bg_mat.albedo_color = Color(0.15, 0.15, 0.15)
		bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bg.material_override = bg_mat
	if fill != null:
		var fill_mesh := BoxMesh.new()
		fill_mesh.size = Vector3(bar_width, bar_height * 0.75, 0.025)
		fill.mesh = fill_mesh
		var fill_mat := StandardMaterial3D.new()
		fill_mat.albedo_color = Color(0.85, 0.2, 0.2)
		fill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fill.material_override = fill_mat


func _refresh() -> void:
	var ratio: float = clampf(_current_health / _max_health, 0.0, 1.0)
	if fill != null:
		fill.scale = Vector3(maxi(ratio, 0.001), 1.0, 1.0)
		fill.position.x = -bar_width * 0.5 * (1.0 - ratio)
		var fill_mat := fill.material_override as StandardMaterial3D
		if fill_mat != null:
			if ratio > 0.5:
				fill_mat.albedo_color = Color(0.25, 0.8, 0.25)
			elif ratio > 0.25:
				fill_mat.albedo_color = Color(0.9, 0.7, 0.15)
			else:
				fill_mat.albedo_color = Color(0.85, 0.2, 0.2)
	if label != null:
		label.text = "%d / %d" % [int(_current_health), int(_max_health)]
