extends Node
## Threaded scene loading with a shared loading screen overlay.

const LoadingScreenScene := preload("res://ui/loading/loading_screen.tscn")
const ArtCatalog := preload("res://scripts/ui/loading_area_art_catalog.gd")

## Minimum time the screen stays visible so tips remain readable.
@export var min_display_seconds: float = 1.15

var _screen: Control
var _layer: CanvasLayer
var _is_loading: bool = false
var _target_path: String = ""
var _elapsed: float = 0.0
var _load_finished: bool = false
var _display_progress: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_layer = CanvasLayer.new()
	_layer.name = "LoadingLayer"
	_layer.layer = 100
	_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_layer)
	_screen = LoadingScreenScene.instantiate()
	_screen.visible = false
	_layer.add_child(_screen)
	set_process(false)


func is_loading() -> bool:
	return _is_loading


## Load a packed scene path with optional area context for artwork/title.
func load_scene(scene_path: String, area_id: StringName = &"game", title_override: String = "") -> void:
	if scene_path.is_empty():
		push_warning("LoadingManager: empty scene path")
		return
	if _is_loading:
		push_warning("LoadingManager: already loading, ignoring %s" % scene_path)
		return
	_is_loading = true
	_target_path = scene_path
	_elapsed = 0.0
	_load_finished = false
	_display_progress = 0.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_screen.visible = true
	_screen.set_context(area_id, title_override)
	_screen.set_progress(0.02, "Gathering resources...")
	var err: Error = ResourceLoader.load_threaded_request(scene_path, "", true)
	if err != OK:
		push_warning("LoadingManager: threaded request failed (%s), falling back" % error_string(err))
		_fallback_change(scene_path)
		return
	set_process(true)


func load_game_world(area_id: StringName = &"village") -> void:
	load_scene(GameManager.GAME_SCENE, area_id, ArtCatalog.title_for(area_id))


func load_main_menu() -> void:
	load_scene(GameManager.MAIN_MENU_SCENE, &"menu", "Main Menu")


func _process(delta: float) -> void:
	if not _is_loading:
		set_process(false)
		return
	_elapsed += delta
	var status: Array = []
	var progress_ratio: float = 0.0
	var load_status: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(
		_target_path,
		status
	)
	if status.size() > 0:
		progress_ratio = float(status[0])
	match load_status:
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_display_progress = maxf(_display_progress, lerpf(_display_progress, progress_ratio, 0.25))
			_screen.set_progress(_display_progress, "Loading world...")
		ResourceLoader.THREAD_LOAD_LOADED:
			_load_finished = true
			_display_progress = maxf(_display_progress, 0.97)
			_screen.set_progress(_display_progress, "Almost ready...")
			if _elapsed >= min_display_seconds:
				_finish_load()
		ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			push_error("LoadingManager: failed to load %s" % _target_path)
			_fallback_change(_target_path)
		_:
			pass
	if _load_finished and _elapsed >= min_display_seconds:
		_finish_load()


func _finish_load() -> void:
	if not _is_loading:
		return
	set_process(false)
	_screen.set_progress(1.0, "Entering...")
	var packed: PackedScene = ResourceLoader.load_threaded_get(_target_path) as PackedScene
	_is_loading = false
	_target_path = ""
	if packed == null:
		push_error("LoadingManager: packed scene missing after load")
		_hide_screen()
		return
	var err: Error = get_tree().change_scene_to_packed(packed)
	if err != OK:
		push_error("LoadingManager: change_scene_to_packed failed (%s)" % error_string(err))
	# Let the new scene mount one frame, then fade the overlay away.
	await get_tree().process_frame
	await get_tree().process_frame
	_hide_screen()


func _fallback_change(scene_path: String) -> void:
	set_process(false)
	_is_loading = false
	_target_path = ""
	_screen.set_progress(1.0, "Entering...")
	get_tree().change_scene_to_file(scene_path)
	await get_tree().process_frame
	_hide_screen()


func _hide_screen() -> void:
	if _screen == null:
		return
	var tween := create_tween()
	tween.tween_property(_screen, "modulate:a", 0.0, 0.25)
	await tween.finished
	_screen.visible = false
	_screen.modulate.a = 1.0
