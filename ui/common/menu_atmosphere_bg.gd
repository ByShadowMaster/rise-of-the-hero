class_name MenuAtmosphereBg
extends ColorRect
## Full-bleed animated fantasy atmosphere for menus.

@export var mist_strength: float = 0.38
@export var shaft_strength: float = 0.24
@export var time_scale: float = 0.18


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_apply_shader()


func _apply_shader() -> void:
	var shader := load("res://shaders/menu_atmosphere.gdshader") as Shader
	if shader == null:
		color = Color(0.05, 0.07, 0.08, 1.0)
		return
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("mist_strength", mist_strength)
	mat.set_shader_parameter("shaft_strength", shaft_strength)
	mat.set_shader_parameter("time_scale", time_scale)
	material = mat
