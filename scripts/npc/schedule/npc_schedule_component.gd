extends Node
## Drives an NPC through a reusable day schedule (work → wander → home → sleep).
## Presentation/movement only — does not alter quests, shops, or dialogue content.

signal activity_changed(activity_name: StringName, day_part: StringName)
signal reached_destination(activity_name: StringName)

const _ScheduleScript := preload("res://scripts/npc/schedule/npc_schedule_data.gd")

@export var enabled: bool = true
@export var schedule: Resource
@export var home_marker: NodePath
@export var work_marker: NodePath
@export var wander_marker: NodePath
## Used when marker paths are empty (local offset from spawn).
@export var work_offset: Vector3 = Vector3(3.5, 0, 1.5)
@export var wander_center_offset: Vector3 = Vector3.ZERO
@export var face_work_direction: Vector3 = Vector3(0, 0, 1)

var current_activity: int = 3 # SLEEP default until first tick
var _host: CharacterBody3D
var _home: Vector3
var _work: Vector3
var _wander_center: Vector3
var _spawn: Vector3
var _target: Vector3
var _has_target: bool = false
var _arrived: bool = false
var _wander_timer: float = 0.0
var _in_dialogue: bool = false
var _builder: Node
var _last_activity: int = -1
var _y_offset: float = 0.0


func _ready() -> void:
	_host = get_parent() as CharacterBody3D
	if _host == null:
		push_warning("NpcScheduleComponent must be a child of CharacterBody3D")
		return
	if schedule == null:
		schedule = _ScheduleScript.new()
	call_deferred("_bootstrap")


func _bootstrap() -> void:
	if _host == null:
		return
	_spawn = _host.global_position
	_y_offset = 0.05
	_resolve_anchors()
	_builder = get_tree().get_first_node_in_group("open_world")
	if _builder != null:
		_builder = _builder.get_node_or_null("World/OpenWorldBuilder")
	if _host.has_signal("interaction_started"):
		_host.interaction_started.connect(_on_interaction_started)
	if _host.has_signal("dialogue_completed"):
		_host.dialogue_completed.connect(_on_dialogue_completed)
	EventBus.time_of_day_changed.connect(_on_time_changed)
	EventBus.day_night_period_changed.connect(_on_period_changed)
	var cycle := get_tree().get_first_node_in_group("day_night_cycle")
	var hour := 8.0
	if cycle != null and "time_of_day" in cycle:
		hour = float(cycle.time_of_day)
	_apply_activity_for_hour(hour, true)


func _physics_process(delta: float) -> void:
	if not enabled or _host == null or schedule == null:
		return
	if _in_dialogue:
		return
	if GameManager != null and GameManager.current_state == GameManager.GameState.PAUSED:
		return
	if GameManager != null and GameManager.current_state == GameManager.GameState.DIALOGUE:
		return
	_update_wander_timer(delta)
	if not _has_target:
		_set_motion_visual(&"idle")
		return
	_move_toward_target(delta)


func get_activity_name() -> StringName:
	return schedule.activity_name(current_activity) if schedule != null else &"sleep"


func force_refresh() -> void:
	var cycle := get_tree().get_first_node_in_group("day_night_cycle")
	var hour := 8.0
	if cycle != null and "time_of_day" in cycle:
		hour = float(cycle.time_of_day)
	_apply_activity_for_hour(hour, true)


func _resolve_anchors() -> void:
	_home = _snap_y(_marker_or_default(home_marker, _spawn))
	_work = _snap_y(_marker_or_default(work_marker, _spawn + work_offset))
	_wander_center = _snap_y(_marker_or_default(wander_marker, _spawn + wander_center_offset))


func _marker_or_default(path: NodePath, fallback: Vector3) -> Vector3:
	if path.is_empty():
		return fallback
	var node := get_node_or_null(path)
	if node is Node3D:
		return (node as Node3D).global_position
	return fallback


func _on_time_changed(hour: float, _period: StringName) -> void:
	if not enabled:
		return
	_apply_activity_for_hour(hour, false)


func _on_period_changed(_period: StringName, hour: float) -> void:
	if not enabled:
		return
	_apply_activity_for_hour(hour, false)


func _apply_activity_for_hour(hour: float, force: bool) -> void:
	if schedule == null:
		return
	var next: int = int(schedule.activity_at_hour(hour))
	if not force and next == _last_activity:
		return
	_last_activity = next
	current_activity = next
	_arrived = false
	_configure_for_activity(current_activity)
	activity_changed.emit(schedule.activity_name(current_activity), schedule.day_part_name(hour))
	EventBus.npc_schedule_changed.emit(_npc_id(), schedule.activity_name(current_activity))


func _configure_for_activity(activity: int) -> void:
	_has_target = false
	match activity:
		_ScheduleScript.Activity.WORK:
			_set_target(_work)
			_set_talk_enabled(bool(schedule.can_talk_while_working))
		_ScheduleScript.Activity.WANDER:
			_pick_wander_target()
			_set_talk_enabled(bool(schedule.can_talk_while_wandering))
		_ScheduleScript.Activity.RETURN_HOME:
			_set_target(_home)
			_set_talk_enabled(bool(schedule.can_talk_while_returning))
		_ScheduleScript.Activity.SLEEP:
			_set_target(_home)
			_set_talk_enabled(bool(schedule.can_talk_while_sleeping))
		_:
			_set_target(_home)


func _set_target(pos: Vector3) -> void:
	_target = _snap_y(pos)
	_has_target = true
	_arrived = false


func _pick_wander_target() -> void:
	var radius: float = float(schedule.wander_radius)
	var angle := randf() * TAU
	var dist := randf_range(radius * 0.25, radius)
	var pos := _wander_center + Vector3(cos(angle) * dist, 0.0, sin(angle) * dist)
	_set_target(pos)
	_wander_timer = float(schedule.wander_repath_seconds) * randf_range(0.7, 1.3)


func _update_wander_timer(delta: float) -> void:
	if current_activity != _ScheduleScript.Activity.WANDER:
		return
	if not _arrived:
		return
	_wander_timer -= delta
	if _wander_timer <= 0.0:
		_pick_wander_target()


func _move_toward_target(delta: float) -> void:
	var pos := _host.global_position
	var flat := Vector3(_target.x - pos.x, 0.0, _target.z - pos.z)
	var dist := flat.length()
	if dist <= float(schedule.arrive_distance):
		_on_arrived()
		return
	var speed: float = float(schedule.move_speed)
	var step: Vector3 = flat.normalized() * speed * delta
	if step.length() > dist:
		step = flat
	pos += step
	pos.y = _sample_ground_y(pos.x, pos.z)
	_host.global_position = pos
	_face_direction(flat)
	_set_motion_visual(&"walk")


func _on_arrived() -> void:
	if _arrived:
		_set_motion_visual(&"idle" if current_activity != _ScheduleScript.Activity.SLEEP else &"sleep")
		return
	_arrived = true
	_has_target = current_activity == _ScheduleScript.Activity.WANDER
	reached_destination.emit(schedule.activity_name(current_activity))
	match current_activity:
		_ScheduleScript.Activity.WORK:
			_face_direction(face_work_direction)
			_set_motion_visual(&"idle")
		_ScheduleScript.Activity.WANDER:
			_set_motion_visual(&"idle")
			_wander_timer = float(schedule.wander_repath_seconds) * randf_range(0.7, 1.3)
		_ScheduleScript.Activity.RETURN_HOME:
			_set_motion_visual(&"idle")
		_ScheduleScript.Activity.SLEEP:
			_set_motion_visual(&"sleep")
		_:
			_set_motion_visual(&"idle")


func _face_direction(dir: Vector3) -> void:
	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.length_squared() < 0.0001:
		return
	var target := _host.global_position + flat.normalized()
	_host.look_at(target, Vector3.UP)
	# Character art often faces -Z; keep upright.
	_host.rotation.x = 0.0
	_host.rotation.z = 0.0


func _set_talk_enabled(allowed: bool) -> void:
	if _host == null:
		return
	var interactable = _host.get("interactable")
	if interactable == null:
		interactable = _host.get_node_or_null("InteractableComponent")
	if interactable != null and interactable.has_method("set_enabled"):
		interactable.call("set_enabled", allowed)


func _set_motion_visual(state: StringName) -> void:
	var visual := _host.get_node_or_null("NpcVisual") if _host != null else null
	if visual != null and visual.has_method("set_motion_state"):
		visual.call("set_motion_state", state)


func _sample_ground_y(x: float, z: float) -> float:
	if _builder != null and _builder.has_method("sample_height"):
		return float(_builder.call("sample_height", x, z)) + _y_offset
	return _spawn.y


func _snap_y(pos: Vector3) -> Vector3:
	pos.y = _sample_ground_y(pos.x, pos.z)
	return pos


func _on_interaction_started(_actor: Node) -> void:
	_in_dialogue = true
	_set_motion_visual(&"idle")


func _on_dialogue_completed(_actor: Node) -> void:
	_in_dialogue = false
	force_refresh()


func _npc_id() -> StringName:
	if _host != null and "npc_id" in _host:
		return _host.npc_id
	return &""
