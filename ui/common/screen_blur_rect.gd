extends ColorRect
## Full-rect screen blur using the back buffer. Place under dark overlays.

@export var blur_size: float = 2.8
@export var vignette: float = 0.35


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_apply_shader()


func _apply_shader() -> void:
	var shader := load("res://shaders/ui_screen_blur.gdshader") as Shader
	if shader == null:
		color = Color(0.05, 0.05, 0.06, 0.85)
		return
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("blur_size", blur_size)
	mat.set_shader_parameter("vignette", vignette)
	material = mat
	color = Color(1, 1, 1, 1)
