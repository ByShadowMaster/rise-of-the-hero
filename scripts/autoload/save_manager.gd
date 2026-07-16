extends Node
## Local JSON save and load system (user://save_slot_1.json).

const SAVE_PATH: String = "user://save_slot_1.json"
const SAVE_VERSION: int = 1

var current_save: SaveData = SaveData.new()
## When true, the next world load restores the player from current_save.
var pending_player_restore: bool = false

var _playtime_base: float = 0.0
var _session_start_sec: float = 0.0
var _session_tracking: bool = false
var _auto_save_elapsed: float = 0.0
var _auto_save_interval: float = 300.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_session_start_sec = _now()
	set_process(true)
	call_deferred("apply_auto_save_settings")


func _process(delta: float) -> void:
	if _auto_save_interval <= 0.0:
		return
	if GameManager == null or GameManager.current_state != GameManager.GameState.PLAYING:
		return
	if not _session_tracking:
		return
	_auto_save_elapsed += delta
	if _auto_save_elapsed < _auto_save_interval:
		return
	_auto_save_elapsed = 0.0
	if save_game(false):
		EventBus.notice.emit("Auto-saved.")


func apply_auto_save_settings() -> void:
	if SettingsManager == null:
		_auto_save_interval = 300.0
		return
	_auto_save_interval = SettingsManager.get_auto_save_interval_seconds()
	_auto_save_elapsed = 0.0


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func get_save_path() -> String:
	return SAVE_PATH


func save_game(show_notice: bool = true) -> bool:
	EventBus.save_requested.emit()
	_capture_all_state()
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		EventBus.save_completed.emit(false)
		if show_notice:
			EventBus.notice.emit("Save failed.")
		return false
	file.store_string(JSON.stringify(current_save.to_dictionary(), "\t"))
	file.close()
	EventBus.save_completed.emit(true)
	if show_notice:
		EventBus.notice.emit("Game saved.")
	return true


func load_game() -> bool:
	EventBus.load_requested.emit()
	if not has_save():
		EventBus.load_completed.emit(false)
		return false
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		EventBus.load_completed.emit(false)
		return false
	var text: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		EventBus.load_completed.emit(false)
		EventBus.notice.emit("Save file is corrupt.")
		return false
	current_save = SaveData.new()
	current_save.from_dictionary(parsed as Dictionary)
	_playtime_base = current_save.playtime_seconds
	_session_start_sec = _now()
	_session_tracking = false
	GameManager.apply_save_data(current_save)
	InventoryManager.apply_save_data(current_save)
	QuestManager.apply_save_data(current_save)
	LoreManager.apply_save_data(current_save)
	pending_player_restore = true
	EventBus.load_completed.emit(true)
	return true


func delete_save() -> void:
	if has_save():
		var dir := DirAccess.open("user://")
		if dir != null:
			dir.remove("save_slot_1.json")
	current_save = SaveData.new()
	pending_player_restore = false
	_reset_playtime(0.0)


func create_new_save() -> void:
	current_save = SaveData.new()
	current_save.version = SAVE_VERSION
	pending_player_restore = false
	_reset_playtime(0.0)


func begin_play_session() -> void:
	_session_start_sec = _now()
	_session_tracking = true
	_auto_save_elapsed = 0.0


func apply_pending_player_restore(player: Node) -> bool:
	if not pending_player_restore or player == null:
		return false
	pending_player_restore = false
	if player.has_method("apply_save_data"):
		player.call("apply_save_data", current_save)
	return true


func _capture_all_state() -> void:
	if current_save == null:
		current_save = SaveData.new()
	current_save.version = SAVE_VERSION
	current_save.saved_at_unix = int(Time.get_unix_time_from_system())
	current_save.playtime_seconds = _get_playtime_seconds()
	_playtime_base = current_save.playtime_seconds
	_session_start_sec = _now()
	GameManager.write_to_save_data(current_save)
	InventoryManager.write_to_save_data(current_save)
	QuestManager.write_to_save_data(current_save)
	LoreManager.write_to_save_data(current_save)
	var player := _find_player()
	if player != null and player.has_method("write_to_save_data"):
		player.call("write_to_save_data", current_save)


func get_playtime_seconds() -> float:
	return _get_playtime_seconds()


func format_playtime(seconds: float = -1.0) -> String:
	var total: int = int(floor(seconds if seconds >= 0.0 else _get_playtime_seconds()))
	var hours: int = total / 3600
	var minutes: int = (total % 3600) / 60
	var secs: int = total % 60
	if hours > 0:
		return "%d:%02d:%02d" % [hours, minutes, secs]
	return "%d:%02d" % [minutes, secs]


func _get_playtime_seconds() -> float:
	if not _session_tracking:
		return _playtime_base
	return _playtime_base + maxf(0.0, _now() - _session_start_sec)


func _reset_playtime(base: float) -> void:
	_playtime_base = base
	_session_start_sec = _now()
	_session_tracking = false


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _find_player() -> Node:
	var tree := get_tree()
	if tree == null:
		return null
	return tree.get_first_node_in_group("player")
