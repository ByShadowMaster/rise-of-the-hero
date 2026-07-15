extends Node
## Dynamic world events while exploring. Ambient notices only — never freezes play.

signal event_spawned(event_id: StringName, site_uid: StringName)
signal event_completed(event_id: StringName, site_uid: StringName)
signal event_expired(event_id: StringName, site_uid: StringName)

const MAX_ACTIVE_EVENTS: int = 2
const SPAWN_CHECK_INTERVAL: float = 22.0
const SPAWN_CHANCE: float = 0.48
const MIN_MOVE_FOR_SPAWN: float = 14.0

var _definitions: Dictionary = {} ## id -> WorldEventData
var _active_sites: Array[WorldEventSite] = []
var _cooldowns: Dictionary = {} ## id -> remaining seconds
var _spawn_timer: float = 8.0
var _uid_counter: int = 0
var _last_player_pos: Vector3 = Vector3.ZERO
var _distance_since_spawn: float = 0.0
var _enabled: bool = true


func _ready() -> void:
	WorldEventCatalog.register_all()
	set_process(true)


func register_event(data: WorldEventData) -> void:
	if data == null or data.id == &"":
		return
	_definitions[data.id] = data


func get_event(event_id: StringName) -> WorldEventData:
	return _definitions.get(event_id) as WorldEventData


func get_all_events() -> Array[WorldEventData]:
	var list: Array[WorldEventData] = []
	for value in _definitions.values():
		if value is WorldEventData:
			list.append(value as WorldEventData)
	return list


func set_enabled(value: bool) -> void:
	_enabled = value


func clear_active_events() -> void:
	for site in _active_sites:
		if is_instance_valid(site):
			site.cleanup()
	_active_sites.clear()


func snap_to_ground(node: Node3D, y_offset: float = 0.0) -> void:
	if node == null:
		return
	var builder := _get_builder()
	if builder != null:
		builder.snap_node(node, y_offset)
		return
	var space := node.get_world_3d()
	if space == null:
		return
	var from := node.global_position + Vector3.UP * 80.0
	var to := node.global_position + Vector3.DOWN * 200.0
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.collision_mask = 1
	var hit := space.direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		node.global_position = hit.position + Vector3.UP * y_offset


func _process(delta: float) -> void:
	_tick_cooldowns(delta)
	if not _enabled:
		return
	if GameManager.current_state != GameManager.GameState.PLAYING:
		return
	var player := _get_player()
	if player == null:
		return
	var pos := player.global_position
	if _last_player_pos != Vector3.ZERO:
		_distance_since_spawn += pos.distance_to(_last_player_pos)
	_last_player_pos = pos
	_spawn_timer -= delta
	if _spawn_timer > 0.0:
		return
	_spawn_timer = SPAWN_CHECK_INTERVAL
	_try_spawn_event(player)


func _tick_cooldowns(delta: float) -> void:
	var keys: Array = _cooldowns.keys()
	for key in keys:
		_cooldowns[key] = float(_cooldowns[key]) - delta
		if float(_cooldowns[key]) <= 0.0:
			_cooldowns.erase(key)


func _try_spawn_event(player: Node3D) -> void:
	_prune_sites()
	if _active_sites.size() >= MAX_ACTIVE_EVENTS:
		return
	if _distance_since_spawn < MIN_MOVE_FOR_SPAWN and not _active_sites.is_empty():
		return
	if randf() > SPAWN_CHANCE:
		return
	var region := GameManager.current_area_id
	var candidates := _eligible_events(region)
	if candidates.is_empty():
		return
	var chosen := _pick_weighted(candidates)
	if chosen == null:
		return
	var position_3d := _find_spawn_position(player, chosen)
	if position_3d == Vector3.INF:
		return
	_spawn_site(chosen, position_3d)
	_distance_since_spawn = 0.0


func _eligible_events(region: StringName) -> Array[WorldEventData]:
	var list: Array[WorldEventData] = []
	for data in _definitions.values():
		var event := data as WorldEventData
		if event == null:
			continue
		if _cooldowns.has(event.id):
			continue
		if _has_active_type(event.event_type):
			continue
		if event.blocked_regions.has(region):
			continue
		if not event.allowed_regions.is_empty() and not event.allowed_regions.has(region):
			continue
		list.append(event)
	return list


func _has_active_type(etype: WorldEventData.EventType) -> bool:
	for site in _active_sites:
		if is_instance_valid(site) and site.event_data != null and site.event_data.event_type == etype:
			return true
	return false


func _pick_weighted(candidates: Array[WorldEventData]) -> WorldEventData:
	var total := 0.0
	for event in candidates:
		total += maxf(0.01, event.weight)
	var roll := randf() * total
	var acc := 0.0
	for event in candidates:
		acc += maxf(0.01, event.weight)
		if roll <= acc:
			return event
	return candidates.back()


func _find_spawn_position(player: Node3D, event: WorldEventData) -> Vector3:
	if event.event_type == WorldEventData.EventType.VILLAGE_DEFENSE:
		return _village_defense_position(player)
	for _i in 12:
		var angle := randf() * TAU
		var dist := randf_range(event.min_distance_from_player, event.max_distance_from_player)
		var candidate := player.global_position + Vector3(cos(angle) * dist, 0.0, sin(angle) * dist)
		if event.event_type == WorldEventData.EventType.VILLAGE_DEFENSE:
			candidate = Vector3(randf_range(-20.0, 20.0), 2.2, randf_range(30.0, 55.0))
		var too_close := false
		for site in _active_sites:
			if is_instance_valid(site) and site.global_position.distance_to(candidate) < 24.0:
				too_close = true
				break
		if too_close:
			continue
		var probe := Node3D.new()
		var root := _events_root()
		if root == null:
			probe.free()
			return Vector3.INF
		root.add_child(probe)
		probe.global_position = candidate
		snap_to_ground(probe, 0.05)
		var result := probe.global_position
		probe.queue_free()
		return result
	return Vector3.INF


func _village_defense_position(player: Node3D) -> Vector3:
	var base := Vector3(randf_range(-18.0, 18.0), 2.2, randf_range(28.0, 52.0))
	if GameManager.current_area_id != &"village":
		# Pull player toward village with a notice; spawn near village edge closest to them.
		base = Vector3(
			clampf(player.global_position.x, -24.0, 24.0),
			2.2,
			clampf(player.global_position.z, 20.0, 60.0)
		)
	var probe := Node3D.new()
	var root := _events_root()
	if root == null:
		probe.free()
		return Vector3.INF
	root.add_child(probe)
	probe.global_position = base
	snap_to_ground(probe, 0.05)
	var result := probe.global_position
	probe.queue_free()
	return result


func _spawn_site(event: WorldEventData, position_3d: Vector3) -> void:
	var root := _events_root()
	if root == null:
		return
	_uid_counter += 1
	var uid := StringName("%s_%d" % [String(event.id), _uid_counter])
	var site := WorldEventSite.new()
	root.add_child(site)
	site.global_position = position_3d
	snap_to_ground(site, 0.05)
	site.setup(event, uid)
	site.site_completed.connect(_on_site_completed)
	site.site_expired.connect(_on_site_expired)
	_active_sites.append(site)
	_cooldowns[event.id] = event.cooldown_seconds
	EventBus.notice.emit("◆ %s — %s" % [event.display_name, event.description])
	EventBus.world_event_started.emit(event.id, uid)
	event_spawned.emit(event.id, uid)
	if event.event_type == WorldEventData.EventType.TRAVELING_MERCHANT:
		AudioManager.play_sfx_id(&"merchant_open")


func _on_site_completed(site: WorldEventSite, rewarded: bool) -> void:
	if site == null or site.event_data == null:
		return
	var event := site.event_data
	if rewarded:
		_grant_rewards(event)
		EventBus.notice.emit("◆ Event complete: %s" % event.display_name)
	event_completed.emit(event.id, site.site_uid)
	EventBus.world_event_completed.emit(event.id, site.site_uid)
	_schedule_cleanup(site, 6.0)


func _on_site_expired(site: WorldEventSite) -> void:
	if site == null or site.event_data == null:
		return
	EventBus.notice.emit("◆ The trail goes quiet… (%s faded)" % site.event_data.display_name)
	event_expired.emit(site.event_data.id, site.site_uid)
	EventBus.world_event_expired.emit(site.event_data.id, site.site_uid)
	_schedule_cleanup(site, 1.0)


func _schedule_cleanup(site: WorldEventSite, delay: float) -> void:
	get_tree().create_timer(delay).timeout.connect(func() -> void:
		_active_sites.erase(site)
		if is_instance_valid(site):
			site.cleanup()
	)


func _grant_rewards(event: WorldEventData) -> void:
	if event.reward_gold > 0:
		InventoryManager.add_gold(event.reward_gold)
	if event.reward_experience > 0:
		var player := _get_player()
		if player != null and player.get("stats") != null:
			player.stats.add_experience(event.reward_experience)
	for i in event.reward_item_ids.size():
		var item_id: StringName = event.reward_item_ids[i]
		var qty := 1
		if i < event.reward_item_quantities.size():
			qty = maxi(1, event.reward_item_quantities[i])
		var item: ItemData = InventoryManager.get_item(item_id)
		if item == null:
			var path := "res://data/items/%s.tres" % String(item_id)
			if ResourceLoader.exists(path):
				item = load(path) as ItemData
				if item != null:
					InventoryManager.register_item(item)
		if item != null:
			InventoryManager.add_item(item, qty)
	var parts: PackedStringArray = PackedStringArray()
	if event.reward_gold > 0:
		parts.append("%dg" % event.reward_gold)
	if event.reward_experience > 0:
		parts.append("%d XP" % event.reward_experience)
	for i in event.reward_item_ids.size():
		var resolved := InventoryManager.get_item(event.reward_item_ids[i])
		var qty := 1
		if i < event.reward_item_quantities.size():
			qty = maxi(1, event.reward_item_quantities[i])
		if resolved != null:
			parts.append("%s x%d" % [resolved.display_name, qty])
	if not parts.is_empty():
		EventBus.notice.emit("◆ Rewards: %s" % ", ".join(parts))


func _prune_sites() -> void:
	var kept: Array[WorldEventSite] = []
	for site in _active_sites:
		if is_instance_valid(site):
			kept.append(site)
	_active_sites = kept


func _events_root() -> Node:
	var world := get_tree().get_first_node_in_group("open_world")
	if world == null:
		return null
	var root := world.get_node_or_null("World/WorldEvents")
	if root != null:
		return root
	var world_node := world.get_node_or_null("World")
	if world_node == null:
		return null
	root = Node3D.new()
	root.name = "WorldEvents"
	world_node.add_child(root)
	return root


func _get_builder() -> OpenWorldBuilder:
	var world := get_tree().get_first_node_in_group("open_world")
	if world == null:
		return null
	return world.get_node_or_null("World/OpenWorldBuilder") as OpenWorldBuilder


func _get_player() -> PlayerController:
	var tree := get_tree()
	if tree == null:
		return null
	for node in tree.get_nodes_in_group("player"):
		if node is PlayerController:
			return node as PlayerController
	return null
