class_name GrayboxWorld
extends Node
## Playable connected graybox: Village → Forest → Dungeon → Boss Arena.

@onready var builder: GrayboxBuilder = $World/GrayboxBuilder
@onready var enemies_root: Node3D = $World/Enemies
@onready var zone_label: Label = %ZoneLabel


func _ready() -> void:
	GameManager.current_state = GameManager.GameState.PLAYING
	if not SaveManager.pending_player_restore:
		GameManager.current_area_id = &"village"
	GameManager.unlock_area(&"forest")
	GameManager.unlock_area(&"dungeon")
	GameManager.unlock_area(&"boss_arena")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	SaveManager.begin_play_session()
	if builder != null:
		builder.build()
	_spawn_all_enemies()
	EventBus.area_entered.connect(_on_area_entered)
	_on_area_entered(GameManager.current_area_id)
	call_deferred("_restore_player_from_save")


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
			zone_label.text = "Zone: Forest"
		&"dungeon":
			zone_label.text = "Zone: Dungeon"
		&"boss_arena":
			zone_label.text = "Zone: Boss Arena"
		_:
			zone_label.text = "Zone: %s" % String(area_id)
