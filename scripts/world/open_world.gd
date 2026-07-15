class_name OpenWorld
extends Node
## Seamless open world: Village → Great Forest → Cave / Ruins / Swamp → Corrupted → Demon Castle.
## Single scene, no region loading screens. Chunk nodes prepared for future streaming.

@onready var builder: OpenWorldBuilder = $World/OpenWorldBuilder as OpenWorldBuilder
@onready var chunks_root: Node3D = $World/Chunks
@onready var enemies_root: Node3D = $World/Enemies
@onready var streamer: OpenWorldStreamer = $World/OpenWorldStreamer as OpenWorldStreamer
@onready var zone_label: Label = %ZoneLabel


func _ready() -> void:
	add_to_group("open_world")
	GameManager.current_state = GameManager.GameState.PLAYING
	if not SaveManager.pending_player_restore:
		GameManager.current_area_id = &"village"
	_unlock_exploration_regions()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	SaveManager.begin_play_session()
	if builder != null:
		builder.build(chunks_root)
	_snap_placed_content()
	_spawn_all_enemies()
	if streamer != null:
		streamer.call_deferred("_collect_chunks")
	EventBus.area_entered.connect(_on_area_entered)
	_on_area_entered(GameManager.current_area_id)
	WorldEventManager.set_enabled(true)
	call_deferred("_restore_player_from_save")


func _unlock_exploration_regions() -> void:
	# Open roads for journey; Demon Castle stays sealed until 4 Key Fragments.
	for area_id in [&"forest", &"cave", &"ruins", &"swamp", &"corrupted"]:
		GameManager.unlock_area(area_id)
	if GameManager.can_enter_demon_castle():
		GameManager.unlock_demon_castle()


func _restore_player_from_save() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		SaveManager.apply_pending_player_restore(player)


func _unhandled_input(event: InputEvent) -> void:
	if GameManager.current_state == GameManager.GameState.GAME_OVER:
		return
	if event.is_action_pressed("pause"):
		GameManager.toggle_pause()
		Input.mouse_mode = (
			Input.MOUSE_MODE_VISIBLE
			if GameManager.current_state == GameManager.GameState.PAUSED
			else Input.MOUSE_MODE_CAPTURED
		)


func _snap_placed_content() -> void:
	if builder == null:
		return
	for group_name in ["npc", "chest", "enemy_spawn", "player_spawn"]:
		for node in get_tree().get_nodes_in_group(group_name):
			if node is Node3D:
				builder.snap_node(node as Node3D, 0.05)
	var player := get_tree().get_first_node_in_group("player")
	if player is Node3D and not SaveManager.pending_player_restore:
		builder.snap_node(player as Node3D, 0.1)
	var pickups := get_node_or_null("World/WorldPickups")
	if pickups != null:
		for node in pickups.get_children():
			if node is Node3D:
				builder.snap_node(node as Node3D, 0.35)


func _spawn_all_enemies() -> void:
	for node in get_tree().get_nodes_in_group("enemy_spawn"):
		if node is SpawnPoint:
			var spawn := node as SpawnPoint
			if spawn.is_player_spawn:
				continue
			if spawn.enemy_data != null and GameManager.defeated_boss_ids.has(spawn.enemy_data.id):
				continue
			spawn.spawn_enemy(enemies_root)


func _on_area_entered(area_id: StringName) -> void:
	if zone_label == null:
		return
	match area_id:
		&"village":
			zone_label.text = "Zone: Village (Safe)"
		&"forest":
			zone_label.text = "Zone: Great Forest"
		&"cave":
			zone_label.text = "Zone: Cave Region"
		&"ruins":
			zone_label.text = "Zone: Ruined Kingdom"
		&"swamp":
			zone_label.text = "Zone: Swamp"
		&"corrupted":
			zone_label.text = "Zone: Corrupted Lands"
		&"demon_castle":
			zone_label.text = "Zone: Demon Castle"
		_:
			zone_label.text = "Zone: %s" % String(area_id)
