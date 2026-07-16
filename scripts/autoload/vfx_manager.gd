extends Node
## Autoload: reusable VFX spawn API + EventBus-driven combat/loot/boss/progression FX.

const _Factory := preload("res://scripts/vfx/vfx_factory.gd")
const _Burst := preload("res://scripts/vfx/vfx_burst.gd")
const _Ids := preload("res://scripts/vfx/vfx_ids.gd")

signal effect_played(effect_id: StringName, global_position: Vector3)

var _world_root: Node3D
var _env_nodes: Dictionary = {} # area_id -> Array[Node]
var _player: Node3D


func _ready() -> void:
	EventBus.damage_dealt.connect(_on_damage_dealt)
	EventBus.enemy_died.connect(_on_enemy_died)
	EventBus.boss_encounter_started.connect(_on_boss_spawn)
	EventBus.boss_defeated.connect(_on_boss_defeated)
	EventBus.boss_phase_changed.connect(_on_boss_phase)
	EventBus.item_picked_up.connect(_on_item_picked_up)
	EventBus.player_leveled_up.connect(_on_level_up)
	EventBus.quest_completed.connect(_on_quest_complete)
	EventBus.player_spawned.connect(_on_player_spawned)
	EventBus.area_entered.connect(_on_area_entered)


func set_world_root(root: Node3D) -> void:
	_world_root = root


func play(effect_id: StringName, global_pos: Vector3, parent: Node = null) -> Node3D:
	var built: Dictionary = _Factory.build(effect_id)
	var particles: GPUParticles3D = built.get("particles") as GPUParticles3D
	if particles == null:
		return null
	var burst: Node3D = _Burst.new() as Node3D
	burst.name = "Vfx_%s" % String(effect_id)
	var host: Node = parent if parent != null else _resolve_parent()
	if host == null:
		particles.queue_free()
		return null
	host.add_child(burst)
	if host is Node3D:
		burst.global_position = global_pos
	else:
		burst.position = global_pos
	burst.call("setup", particles, float(built.get("lifetime", 1.0)))
	effect_played.emit(effect_id, global_pos)
	return burst


func play_at_node(effect_id: StringName, node: Node3D, offset: Vector3 = Vector3.ZERO) -> Node3D:
	if node == null or not is_instance_valid(node):
		return null
	return play(effect_id, node.global_position + offset, _resolve_parent())


func attach_looping(effect_id: StringName, parent: Node3D, local_pos: Vector3 = Vector3.ZERO) -> GPUParticles3D:
	if parent == null:
		return null
	var built: Dictionary = _Factory.build(effect_id)
	var particles: GPUParticles3D = built.get("particles") as GPUParticles3D
	if particles == null:
		return null
	particles.one_shot = false
	particles.emitting = true
	parent.add_child(particles)
	particles.position = local_pos
	return particles


func clear_area_fx() -> void:
	for key in _env_nodes.keys():
		_free_list(_env_nodes[key])
	_env_nodes.clear()


func _resolve_parent() -> Node:
	if _world_root != null and is_instance_valid(_world_root):
		return _world_root
	var tree := get_tree()
	if tree == null:
		return null
	var world := tree.get_first_node_in_group("vfx_world")
	if world != null:
		return world
	return tree.current_scene


func _on_player_spawned(player: Node) -> void:
	if player is Node3D:
		_player = player as Node3D
	_ensure_sword_trail(player)
	if _world_root == null:
		var scene := get_tree().current_scene
		if scene != null:
			var world := scene.get_node_or_null("World")
			if world is Node3D:
				_world_root = world as Node3D
				_world_root.add_to_group("vfx_world")


func _ensure_sword_trail(player: Node) -> void:
	if player == null:
		return
	var sword := player.get_node_or_null("CameraPivot/SwordWeapon")
	if sword == null:
		return
	if sword.get_node_or_null("SwordTrailVfx") != null:
		return
	var trail := Node3D.new()
	trail.name = "SwordTrailVfx"
	trail.set_script(load("res://scripts/vfx/sword_trail_vfx.gd"))
	sword.add_child(trail)


func _on_damage_dealt(target: Node, info: DamageInfo) -> void:
	if info == null or info.amount <= 0:
		return
	var pos := info.hit_position
	if pos == Vector3.ZERO and target is Node3D:
		pos = (target as Node3D).global_position + Vector3(0, 1.0, 0)
	elif pos == Vector3.ZERO:
		return
	play(_Ids.HIT_SPARKS, pos)
	if info.is_critical:
		play(_Ids.CRITICAL_HIT, pos + Vector3(0, 0.2, 0))
	_spawn_damage_number(pos, info)


func _on_enemy_died(enemy: Node, _enemy_id: StringName) -> void:
	# Boss death FX is handled by boss_defeated to avoid double bursts.
	if enemy != null and enemy.is_in_group("boss"):
		return
	if enemy is Node3D:
		play(_Ids.ENEMY_DEATH, (enemy as Node3D).global_position + Vector3(0, 0.8, 0))


func _on_boss_spawn(boss_id: StringName) -> void:
	var boss := _find_boss(boss_id)
	if boss is Node3D:
		play(_Ids.BOSS_SPAWN, (boss as Node3D).global_position)


func _on_boss_defeated(boss_id: StringName) -> void:
	var boss := _find_boss(boss_id)
	var pos := Vector3.ZERO
	if boss is Node3D:
		pos = (boss as Node3D).global_position
	elif _player != null:
		pos = _player.global_position + _player.global_transform.basis.z * -4.0
	if pos != Vector3.ZERO:
		play(_Ids.BOSS_DEATH, pos + Vector3(0, 1.2, 0))


func _on_boss_phase(boss_id: StringName, _phase: int) -> void:
	var boss := _find_boss(boss_id)
	if boss is Node3D:
		play(_Ids.BOSS_PHASE, (boss as Node3D).global_position + Vector3(0, 1.0, 0))


func _on_item_picked_up(item: ItemData, _quantity: int) -> void:
	if item == null or _player == null:
		return
	var rarity := ItemData.get_rarity(item)
	if rarity == ItemData.ItemRarity.RARE or rarity == ItemData.ItemRarity.EPIC or rarity == ItemData.ItemRarity.LEGENDARY:
		play(_Ids.RARE_ITEM_BEAM, _player.global_position + Vector3(0, 0.2, 0))


func _on_level_up(_new_level: int) -> void:
	if _player != null:
		play(_Ids.LEVEL_UP, _player.global_position + Vector3(0, 0.1, 0))


func _on_quest_complete(_quest_id: StringName) -> void:
	if _player != null:
		play(_Ids.QUEST_COMPLETE, _player.global_position + Vector3(0, 0.2, 0))


func _on_area_entered(area_id: StringName) -> void:
	_apply_environment_for_area(String(area_id))


func _apply_environment_for_area(area_id: String) -> void:
	clear_area_fx()
	if _player == null:
		return
	var anchor := Node3D.new()
	anchor.name = "EnvVfxAnchor"
	_resolve_parent().add_child(anchor)
	anchor.global_position = _player.global_position
	var list: Array = []
	_env_nodes[area_id] = list
	match area_id:
		"village":
			list.append(attach_looping(_Ids.AMBIENT, anchor, Vector3(0, 1.5, 0)))
			list.append(attach_looping(_Ids.DUST, anchor, Vector3(0, 0.4, 0)))
		"forest":
			list.append(attach_looping(_Ids.AMBIENT, anchor, Vector3(0, 2.0, 0)))
			list.append(attach_looping(_Ids.FOG_PUFF, anchor, Vector3(0, 1.0, 0)))
			list.append(attach_looping(_Ids.DUST, anchor, Vector3(0, 0.3, 0)))
		"cave", "ruins":
			list.append(attach_looping(_Ids.DUST, anchor, Vector3(0, 0.5, 0)))
			list.append(attach_looping(_Ids.FOG_PUFF, anchor, Vector3(0, 0.8, 0)))
		"swamp":
			list.append(attach_looping(_Ids.FOG_PUFF, anchor, Vector3(0, 0.6, 0)))
			list.append(attach_looping(_Ids.AMBIENT, anchor, Vector3(0, 1.2, 0)))
		"corrupted", "demon_castle":
			list.append(attach_looping(_Ids.FIRE, anchor, Vector3(2.5, 0.2, 2.0)))
			list.append(attach_looping(_Ids.FIRE, anchor, Vector3(-2.5, 0.2, -1.5)))
			list.append(attach_looping(_Ids.FOG_PUFF, anchor, Vector3(0, 1.0, 0)))
		_:
			list.append(attach_looping(_Ids.AMBIENT, anchor, Vector3(0, 1.5, 0)))
	# Follow player softly.
	anchor.set_meta("follow_player", true)
	if not is_processing():
		set_process(true)


func _process(delta: float) -> void:
	if _player == null:
		return
	for key in _env_nodes.keys():
		var list: Array = _env_nodes[key]
		for node in list:
			if node is Node and is_instance_valid(node):
				var parent := (node as Node).get_parent()
				if parent is Node3D and parent.has_meta("follow_player"):
					(parent as Node3D).global_position = (parent as Node3D).global_position.lerp(_player.global_position, clampf(delta * 1.5, 0.0, 1.0))


func _spawn_damage_number(world_pos: Vector3, info: DamageInfo) -> void:
	if SettingsManager == null or not SettingsManager.show_damage_numbers:
		return
	var host := _resolve_parent()
	if host == null:
		return
	var label := Label3D.new()
	label.text = str(info.amount)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = 48 if info.is_critical else 36
	label.outline_size = 8
	label.modulate = Color(1.0, 0.85, 0.2) if info.is_critical else Color(1.0, 0.35, 0.3)
	label.outline_modulate = Color(0.05, 0.02, 0.02, 0.9)
	host.add_child(label)
	label.global_position = world_pos + Vector3(randf_range(-0.15, 0.15), 0.35, randf_range(-0.15, 0.15))
	var tween := label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "global_position:y", label.global_position.y + 1.1, 0.7)
	tween.tween_property(label, "modulate:a", 0.0, 0.7).set_delay(0.15)
	tween.chain().tween_callback(label.queue_free)


func _find_boss(boss_id: StringName) -> Node:
	var bosses: Array[Node] = get_tree().get_nodes_in_group("boss")
	for boss in bosses:
		if boss == null:
			continue
		if "boss_data" in boss and boss.boss_data != null and boss.boss_data.id == boss_id:
			return boss
		if "enemy_data" in boss and boss.enemy_data != null and boss.enemy_data.id == boss_id:
			return boss
	return null


func _free_list(list: Variant) -> void:
	if list is Array:
		for node in list:
			if node is Node and is_instance_valid(node):
				var parent := (node as Node).get_parent()
				(node as Node).queue_free()
				if parent is Node3D and parent.name == "EnvVfxAnchor" and is_instance_valid(parent):
					parent.queue_free()
