extends Node
## Region fog multipliers + stationary fire seeding. Works with DayNightCycle.

const _Ids := preload("res://scripts/vfx/vfx_ids.gd")

@export var world_environment_path: NodePath = NodePath("../WorldEnvironment")
@export var chunks_path: NodePath = NodePath("../Chunks")
@export var day_night_path: NodePath = NodePath("../DayNightCycle")

var _env: Environment
var _day_night: Node
var _fire_seeded: bool = false
var _current_area: String = "village"


func _ready() -> void:
	call_deferred("_bind")
	EventBus.area_entered.connect(_on_area_entered)


func _bind() -> void:
	var we := get_node_or_null(world_environment_path) as WorldEnvironment
	if we != null and we.environment != null:
		_env = we.environment
	_day_night = get_node_or_null(day_night_path)
	if _day_night == null:
		_day_night = get_tree().get_first_node_in_group("day_night_cycle")
	var world := get_parent()
	if world is Node3D and VfxManager != null:
		VfxManager.set_world_root(world as Node3D)
		(world as Node3D).add_to_group("vfx_world")
	_seed_stationary_fires()
	_on_area_entered(GameManager.current_area_id)


func _on_area_entered(area_id: StringName) -> void:
	_current_area = String(area_id)
	_apply_zone_atmosphere(_current_area)


func _apply_zone_atmosphere(area_id: String) -> void:
	var density_mult := 1.0
	var tint := Color(1, 1, 1, 1)
	var sky_override := &""
	match area_id:
		"village":
			density_mult = 0.75
			tint = Color(1.05, 1.05, 1.08)
		"forest":
			density_mult = 1.25
			tint = Color(0.88, 1.05, 0.85)
		"cave", "ruins":
			density_mult = 1.55
			tint = Color(0.85, 0.88, 0.95)
		"swamp":
			density_mult = 2.1
			tint = Color(0.8, 1.05, 0.75)
		"corrupted":
			density_mult = 1.7
			tint = Color(1.15, 0.7, 0.9)
			sky_override = &"alien"
		"demon_castle":
			density_mult = 1.6
			tint = Color(1.1, 0.65, 0.7)
			sky_override = &"alien"
		_:
			density_mult = 1.0
			tint = Color(1, 1, 1)

	if _day_night != null and _day_night.has_method("set_zone_atmosphere"):
		_day_night.call("set_zone_atmosphere", density_mult, tint, sky_override)
	elif _env != null:
		# Fallback when day/night is absent.
		_env.fog_enabled = true
		_env.fog_density = 0.0045 * density_mult
		_env.fog_light_color = Color(0.62, 0.68, 0.72) * tint


func _seed_stationary_fires() -> void:
	if _fire_seeded or VfxManager == null:
		return
	var chunks := get_node_or_null(chunks_path)
	var root := chunks if chunks != null else get_parent()
	if root == null:
		return
	_fire_seeded = true
	_scan_fire_props(root)
	if _day_night != null and _day_night.has_method("refresh_night_lights"):
		_day_night.call("refresh_night_lights")


func _scan_fire_props(node: Node) -> void:
	if node is Node3D:
		var path := String(node.scene_file_path).to_lower()
		var n := String(node.name).to_lower()
		if path.contains("fire-basket") or path.contains("campfire") or n.contains("fire-basket") or n.contains("campfire"):
			VfxManager.attach_looping(_Ids.FIRE, node as Node3D, Vector3(0, 0.55, 0))
			_ensure_night_light(node as Node3D)
	for child in node.get_children():
		_scan_fire_props(child)


func _ensure_night_light(host: Node3D) -> void:
	if host.get_node_or_null("NightOmniLight") != null:
		return
	var light := OmniLight3D.new()
	light.name = "NightOmniLight"
	light.light_color = Color(1.0, 0.55, 0.25)
	light.light_energy = 0.2
	light.omni_range = 8.0
	light.shadow_enabled = false
	light.add_to_group("night_light")
	host.add_child(light)
	light.position = Vector3(0, 0.8, 0)
