extends Node3D
## Assigns per-role work/wander offsets for child village NPCs.

const ROLE_OFFSETS := {
	"village_elder": {"work": Vector3(-2.0, 0, 3.0), "wander": Vector3(0, 0, 0), "radius": 5.0},
	"merchant": {"work": Vector3(2.5, 0, 0.5), "wander": Vector3(1.0, 0, 2.0), "radius": 4.5},
	"blacksmith": {"work": Vector3(2.0, 0, -1.5), "wander": Vector3(0, 0, 1.0), "radius": 4.0},
	"healer": {"work": Vector3(-2.0, 0, -1.0), "wander": Vector3(0, 0, 1.5), "radius": 4.0},
	"alchemist": {"work": Vector3(-1.5, 0, 2.0), "wander": Vector3(1.0, 0, 0), "radius": 4.5},
	"guard_captain": {"work": Vector3(0, 0, 4.0), "wander": Vector3(3.0, 0, 0), "radius": 8.0},
	"farmer": {"work": Vector3(-4.0, 0, 2.0), "wander": Vector3(-2.0, 0, 0), "radius": 9.0},
	"hunter": {"work": Vector3(3.0, 0, -2.0), "wander": Vector3(2.0, 0, -3.0), "radius": 10.0},
	"scholar": {"work": Vector3(-1.0, 0, -2.5), "wander": Vector3(0, 0, -1.0), "radius": 5.0},
	"seer": {"work": Vector3(1.5, 0, -2.0), "wander": Vector3(0, 0, -2.0), "radius": 5.5},
}


func _ready() -> void:
	call_deferred("_apply")


func _apply() -> void:
	for child in get_children():
		_configure_npc(child)


func _configure_npc(npc: Node) -> void:
	var schedule_node := npc.get_node_or_null("NpcSchedule")
	if schedule_node == null:
		return
	var npc_id := String(npc.get("npc_id")) if "npc_id" in npc else ""
	if npc_id.begins_with("event_"):
		schedule_node.set("enabled", false)
		return
	# class_name checks without hard failing if classes not cached
	var script_path := ""
	if npc.get_script() != null:
		script_path = String(npc.get_script().resource_path)
	if script_path.contains("event_traveler") or script_path.contains("event_merchant"):
		schedule_node.set("enabled", false)
		return
	var entry: Dictionary = ROLE_OFFSETS.get(npc_id, {})
	if entry.is_empty():
		return
	schedule_node.set("enabled", true)
	schedule_node.set("work_offset", entry.get("work", Vector3(3.5, 0, 1.5)))
	schedule_node.set("wander_center_offset", entry.get("wander", Vector3.ZERO))
	var sched: Resource = schedule_node.get("schedule")
	if sched != null:
		var unique: Resource = sched.duplicate(true)
		unique.wander_radius = float(entry.get("radius", 7.0))
		schedule_node.set("schedule", unique)
	# Re-resolve anchors after offsets change.
	if schedule_node.has_method("_resolve_anchors"):
		schedule_node.call("_resolve_anchors")
	if schedule_node.has_method("force_refresh"):
		schedule_node.call_deferred("force_refresh")
