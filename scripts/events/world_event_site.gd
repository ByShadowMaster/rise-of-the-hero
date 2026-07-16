class_name WorldEventSite
extends Node3D
## Runtime instance of a world event. Ambient beacon; never freezes gameplay.

signal site_completed(site: WorldEventSite, rewarded: bool)
signal site_expired(site: WorldEventSite)

const NPC_SCENE := preload("res://scenes/npcs/graybox_npc.tscn")
const ENEMY_PATHS := {
	&"wolf": "res://data/enemies/wolf.tres",
	&"slime": "res://data/enemies/slime.tres",
	&"spider": "res://data/enemies/spider.tres",
	&"skeleton": "res://data/enemies/skeleton.tres",
	&"demon": "res://data/enemies/demon.tres",
}

var event_data: WorldEventData
var site_uid: StringName = &""
var discovered: bool = false
var completed: bool = false

var _lifetime_left: float = 0.0
var _enemies: Array[Node] = []
var _pickups_remaining: int = 0
var _npc: Node = null
var _rewarded: bool = false
var _beacon: MeshInstance3D
var _label: Label3D
var _discover_area: Area3D


func setup(data: WorldEventData, uid: StringName) -> void:
	event_data = data
	site_uid = uid
	_lifetime_left = data.lifetime_seconds
	name = "WorldEvent_%s" % String(uid)
	_build_beacon()
	_build_discover_area()
	call_deferred("_spawn_content")


func _process(delta: float) -> void:
	if completed:
		return
	_lifetime_left -= delta
	if _beacon != null:
		_beacon.rotate_y(delta * 1.2)
		var pulse := 0.85 + 0.15 * sin(Time.get_ticks_msec() * 0.004)
		_beacon.scale = Vector3.ONE * pulse
	if _lifetime_left <= 0.0:
		_expire()
		return
	_check_completion()


func _build_beacon() -> void:
	_beacon = MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.35
	mesh.height = 0.7
	_beacon.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = event_data.beacon_color
	mat.emission_enabled = true
	mat.emission = event_data.beacon_color
	mat.emission_energy_multiplier = 1.4
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_beacon.material_override = mat
	_beacon.position = Vector3(0, 1.6, 0)
	add_child(_beacon)
	_label = Label3D.new()
	_label.text = event_data.display_name
	_label.font_size = 36
	_label.outline_size = 6
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.position = Vector3(0, 2.4, 0)
	_label.modulate = event_data.beacon_color
	add_child(_label)


func _build_discover_area() -> void:
	_discover_area = Area3D.new()
	_discover_area.collision_layer = 0
	_discover_area.collision_mask = 2
	_discover_area.monitoring = true
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = maxf(8.0, event_data.discover_radius)
	shape.shape = sphere
	_discover_area.add_child(shape)
	add_child(_discover_area)
	_discover_area.body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node) -> void:
	if completed or body == null or not body.is_in_group("player"):
		return
	if not discovered:
		discovered = true
		EventBus.notice.emit("◆ You found: %s" % event_data.display_name)
		EventBus.world_event_discovered.emit(event_data.id, site_uid)


func _spawn_content() -> void:
	if event_data == null:
		return
	match event_data.event_type:
		WorldEventData.EventType.TRAVELING_MERCHANT:
			_spawn_merchant()
		WorldEventData.EventType.LOST_TRAVELER:
			_spawn_traveler()
		WorldEventData.EventType.HIDDEN_TREASURE:
			_spawn_treasure()
		WorldEventData.EventType.ABANDONED_CAMP:
			_spawn_camp()
		WorldEventData.EventType.RESOURCE_CARAVAN:
			_spawn_caravan()
		WorldEventData.EventType.BANDIT_AMBUSH, \
		WorldEventData.EventType.WOLF_PACK, \
		WorldEventData.EventType.VILLAGE_DEFENSE:
			_spawn_enemies(maxi(1, event_data.enemy_count), false)
		WorldEventData.EventType.RARE_ENEMY:
			_spawn_enemies(1, true)
		_:
			_spawn_treasure()


func _spawn_enemies(count: int, rare: bool) -> void:
	var parent := _enemies_parent()
	var base := _load_enemy_data(event_data.enemy_id)
	if base == null or parent == null:
		return
	for i in count:
		var data: EnemyData = base.duplicate(true) as EnemyData
		if rare:
			data.id = StringName("%s_rare" % String(base.id))
			data.display_name = "Rare %s" % base.display_name
			data.max_health = int(base.max_health * 1.8)
			data.attack_damage = int(base.attack_damage * 1.4)
			data.experience_reward = int(base.experience_reward * 2.5)
			data.gold_reward_min = base.gold_reward_min + 8
			data.gold_reward_max = base.gold_reward_max + 18
		var offset := Vector3(randf_range(-4.0, 4.0), 0.0, randf_range(-4.0, 4.0))
		var enemy := _instantiate_enemy(data, parent, global_position + offset)
		if enemy != null:
			_enemies.append(enemy)
			if enemy.has_signal("tree_exiting"):
				enemy.tree_exiting.connect(_on_enemy_tree_exiting.bind(enemy))


func _instantiate_enemy(data: EnemyData, parent: Node, pos: Vector3) -> Node:
	if data == null or data.scene == null:
		return null
	var instance: Node = data.scene.instantiate()
	if instance is EnemyBase:
		(instance as EnemyBase).enemy_data = data
	parent.add_child(instance)
	if instance is Node3D:
		(instance as Node3D).global_position = pos
		WorldEventManager.snap_to_ground(instance as Node3D, 0.05)
	return instance


func _load_enemy_data(enemy_id: StringName) -> EnemyData:
	var path: String = ENEMY_PATHS.get(enemy_id, ENEMY_PATHS[&"wolf"])
	if not ResourceLoader.exists(path):
		return null
	return load(path) as EnemyData


func _spawn_merchant() -> void:
	_npc = _spawn_event_npc(preload("res://scripts/npc/event_merchant_npc.gd"))


func _spawn_traveler() -> void:
	_npc = _spawn_event_npc(preload("res://scripts/npc/event_traveler_npc.gd"))


func _spawn_event_npc(npc_script: Script) -> Node:
	var npc: Node = NPC_SCENE.instantiate()
	npc.set_script(npc_script)
	add_child(npc)
	if npc is Node3D:
		(npc as Node3D).position = Vector3.ZERO
	if npc.has_signal("dialogue_completed"):
		npc.dialogue_completed.connect(_on_npc_helped)
	return npc


func _spawn_treasure() -> void:
	_spawn_pickup_reward(global_position + Vector3(0.5, 0.2, 0.5), null, 0, randi_range(25, 55))
	_spawn_pickup_item(&"iron_ore", 2, Vector3(-0.8, 0.2, 0.4))


func _spawn_camp() -> void:
	_spawn_pickup_item(&"wood", 3, Vector3(1.2, 0.2, 0.0))
	_spawn_pickup_item(&"health_potion", 1, Vector3(-1.0, 0.2, 1.0))
	_spawn_pickup_reward(global_position + Vector3(0.0, 0.2, -1.2), null, 0, randi_range(12, 28))
	if event_data.enemy_count > 0:
		_spawn_enemies(event_data.enemy_count, false)


func _spawn_caravan() -> void:
	_spawn_pickup_item(&"wood", 4, Vector3(1.5, 0.2, 0.5))
	_spawn_pickup_item(&"stone", 3, Vector3(-1.2, 0.2, 0.8))
	_spawn_pickup_item(&"iron_ore", 2, Vector3(0.2, 0.2, -1.4))
	if event_data.enemy_count > 0:
		_spawn_enemies(event_data.enemy_count, false)


func _spawn_pickup_item(item_id: StringName, qty: int, local_offset: Vector3) -> void:
	var item: ItemData = InventoryManager.get_item(item_id)
	if item == null:
		var path := "res://data/items/%s.tres" % String(item_id)
		if ResourceLoader.exists(path):
			item = load(path) as ItemData
			if item != null:
				InventoryManager.register_item(item)
	_spawn_pickup_reward(global_position + local_offset, item, qty, 0)


func _spawn_pickup_reward(world_pos: Vector3, item: ItemData, qty: int, gold: int) -> void:
	var parent := _pickups_parent()
	var pickup := InventoryManager.spawn_world_pickup(parent, world_pos, item, qty, gold)
	if pickup == null:
		return
	_pickups_remaining += 1
	pickup.tree_exiting.connect(func() -> void:
		_pickups_remaining = maxi(0, _pickups_remaining - 1)
	)
	WorldEventManager.snap_to_ground(pickup as Node3D, 0.35)


func _on_npc_helped(_actor: Node = null) -> void:
	if completed:
		return
	# Talking / trading counts as participation.
	discovered = true
	_complete(true)


func _on_enemy_tree_exiting(enemy: Node) -> void:
	_enemies.erase(enemy)


func _check_completion() -> void:
	if completed or not discovered:
		return
	match event_data.event_type:
		WorldEventData.EventType.BANDIT_AMBUSH, \
		WorldEventData.EventType.WOLF_PACK, \
		WorldEventData.EventType.VILLAGE_DEFENSE, \
		WorldEventData.EventType.RARE_ENEMY:
			_prune_enemies()
			if _enemies.is_empty():
				_complete(true)
		WorldEventData.EventType.HIDDEN_TREASURE, \
		WorldEventData.EventType.ABANDONED_CAMP, \
		WorldEventData.EventType.RESOURCE_CARAVAN:
			_prune_enemies()
			if _pickups_remaining <= 0 and _enemies.is_empty():
				_complete(true)
		WorldEventData.EventType.TRAVELING_MERCHANT, \
		WorldEventData.EventType.LOST_TRAVELER:
			pass
		_:
			if _pickups_remaining <= 0 and _enemies.is_empty():
				_complete(true)


func _prune_enemies() -> void:
	var alive: Array[Node] = []
	for enemy in _enemies:
		if is_instance_valid(enemy) and not enemy.is_queued_for_deletion():
			alive.append(enemy)
	_enemies = alive


func _complete(grant_reward: bool) -> void:
	if completed:
		return
	completed = true
	_rewarded = grant_reward
	if _label != null:
		_label.text = "%s (Cleared)" % event_data.display_name
	if _beacon != null:
		_beacon.visible = false
	site_completed.emit(self, grant_reward)


func _expire() -> void:
	if completed:
		return
	completed = true
	site_expired.emit(self)


func cleanup() -> void:
	for enemy in _enemies:
		if is_instance_valid(enemy):
			enemy.queue_free()
	_enemies.clear()
	if is_instance_valid(_npc):
		_npc.queue_free()
	queue_free()


func _enemies_parent() -> Node:
	var world := get_tree().get_first_node_in_group("open_world")
	if world != null:
		var enemies := world.get_node_or_null("World/Enemies")
		if enemies != null:
			return enemies
	return get_parent()


func _pickups_parent() -> Node:
	var world := get_tree().get_first_node_in_group("open_world")
	if world != null:
		var pickups := world.get_node_or_null("World/WorldPickups")
		if pickups != null:
			return pickups
		var events := world.get_node_or_null("World/WorldEvents")
		if events != null:
			return events
	return self
