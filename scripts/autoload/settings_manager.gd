extends Node
## Global settings: load/save to user://settings.cfg, apply immediately.

signal settings_changed(section: StringName)

const CONFIG_PATH: String = "user://settings.cfg"

const RESOLUTION_PRESETS: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
]

const REBINDABLE_ACTIONS: PackedStringArray = [
	"move_forward",
	"move_back",
	"move_left",
	"move_right",
	"jump",
	"attack",
	"block",
	"dodge",
	"toggle_inventory",
	"toggle_quest_log",
	"interact",
]

const ACTION_LABELS := {
	"move_forward": "CTRL_ACTION_MOVE_FORWARD",
	"move_back": "CTRL_ACTION_MOVE_BACK",
	"move_left": "CTRL_ACTION_MOVE_LEFT",
	"move_right": "CTRL_ACTION_MOVE_RIGHT",
	"jump": "CTRL_ACTION_JUMP",
	"attack": "CTRL_ACTION_ATTACK",
	"block": "CTRL_ACTION_BLOCK",
	"dodge": "CTRL_ACTION_DODGE",
	"toggle_inventory": "CTRL_ACTION_INVENTORY",
	"toggle_quest_log": "CTRL_ACTION_JOURNAL",
	"interact": "CTRL_ACTION_INTERACT",
}

## Graphics
enum WindowModeSetting {
	WINDOWED = 0,
	BORDERLESS = 1,
	FULLSCREEN = 2,
}

enum AntiAliasingSetting {
	OFF = 0,
	MSAAx2 = 1,
	MSAAx4 = 2,
	MSAAx8 = 3,
}

enum ShadowQualitySetting {
	OFF = 0,
	LOW = 1,
	MEDIUM = 2,
	HIGH = 3,
	ULTRA = 4,
}

enum ViewDistanceSetting {
	NEAR = 0,
	MEDIUM = 1,
	FAR = 2,
	ULTRA = 3,
}

var window_mode: int = WindowModeSetting.WINDOWED
var fullscreen: bool = false ## Legacy mirror of window_mode == FULLSCREEN
var vsync: bool = true
var max_fps: int = 0
var resolution_index: int = 0
var render_scale: float = 1.0
var anti_aliasing: int = AntiAliasingSetting.MSAAx2
var shadow_quality: int = ShadowQualitySetting.HIGH
var view_distance: int = ViewDistanceSetting.FAR
var post_processing: bool = true

## Audio (linear 0–1)
var master_volume: float = 1.0
var music_volume: float = 1.0
var sfx_volume: float = 1.0
var ambient_volume: float = 0.7
var ui_volume: float = 1.0

## Gameplay
enum AutoSaveFrequency {
	OFF = 0,
	ONE_MINUTE = 1,
	FIVE_MINUTES = 2,
	TEN_MINUTES = 3,
}

## General / localization (UI strings — expand later)
enum LanguageSetting {
	ENGLISH = 0,
	SPANISH = 1,
}

const AUTO_SAVE_SECONDS: Array[float] = [0.0, 60.0, 300.0, 600.0]
const LANGUAGE_CODES: PackedStringArray = ["en", "es"]
const LANGUAGE_LABELS: PackedStringArray = ["English", "Español"]

var field_of_view: float = 75.0
var show_loading_tips: bool = true
var show_hud_hints: bool = true
var camera_shake: bool = true
var show_damage_numbers: bool = true
var auto_loot: bool = false
var auto_save_frequency: int = AutoSaveFrequency.FIVE_MINUTES
var language: int = LanguageSetting.ENGLISH

## Controls
var mouse_sensitivity: float = 1.0
var invert_y: bool = false
var controller_vibration: bool = true

var _config: ConfigFile = ConfigFile.new()
var _suppress_save: bool = false
var _default_action_events: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_capture_default_bindings()
	load_settings()
	call_deferred("apply_all")


func load_settings() -> void:
	_suppress_save = true
	var err: Error = _config.load(CONFIG_PATH)
	if err != OK:
		_suppress_save = false
		return
	fullscreen = bool(_config.get_value("graphics", "fullscreen", fullscreen))
	window_mode = int(_config.get_value("graphics", "window_mode", -1))
	if window_mode < 0:
		window_mode = WindowModeSetting.FULLSCREEN if fullscreen else WindowModeSetting.WINDOWED
	window_mode = clampi(window_mode, 0, 2)
	fullscreen = window_mode == WindowModeSetting.FULLSCREEN
	vsync = bool(_config.get_value("graphics", "vsync", vsync))
	max_fps = int(_config.get_value("graphics", "max_fps", max_fps))
	resolution_index = clampi(int(_config.get_value("graphics", "resolution_index", resolution_index)), 0, RESOLUTION_PRESETS.size() - 1)
	render_scale = clampf(float(_config.get_value("graphics", "render_scale", render_scale)), 0.5, 2.0)
	anti_aliasing = clampi(int(_config.get_value("graphics", "anti_aliasing", anti_aliasing)), 0, 3)
	shadow_quality = clampi(int(_config.get_value("graphics", "shadow_quality", shadow_quality)), 0, 4)
	view_distance = clampi(int(_config.get_value("graphics", "view_distance", view_distance)), 0, 3)
	post_processing = bool(_config.get_value("graphics", "post_processing", post_processing))
	master_volume = clampf(float(_config.get_value("audio", "master_volume", master_volume)), 0.0, 1.0)
	music_volume = clampf(float(_config.get_value("audio", "music_volume", music_volume)), 0.0, 1.0)
	sfx_volume = clampf(float(_config.get_value("audio", "sfx_volume", sfx_volume)), 0.0, 1.0)
	ambient_volume = clampf(float(_config.get_value("audio", "ambient_volume", ambient_volume)), 0.0, 1.0)
	ui_volume = clampf(float(_config.get_value("audio", "ui_volume", ui_volume)), 0.0, 1.0)
	field_of_view = clampf(float(_config.get_value("gameplay", "field_of_view", field_of_view)), 60.0, 120.0)
	show_loading_tips = bool(_config.get_value("gameplay", "show_loading_tips", show_loading_tips))
	show_hud_hints = bool(_config.get_value("gameplay", "show_hud_hints", show_hud_hints))
	camera_shake = bool(_config.get_value("gameplay", "camera_shake", camera_shake))
	show_damage_numbers = bool(_config.get_value("gameplay", "show_damage_numbers", show_damage_numbers))
	auto_loot = bool(_config.get_value("gameplay", "auto_loot", auto_loot))
	auto_save_frequency = clampi(int(_config.get_value("gameplay", "auto_save_frequency", auto_save_frequency)), 0, 3)
	language = clampi(int(_config.get_value("general", "language", language)), 0, LANGUAGE_CODES.size() - 1)
	mouse_sensitivity = clampf(float(_config.get_value("controls", "mouse_sensitivity", mouse_sensitivity)), 0.25, 3.0)
	invert_y = bool(_config.get_value("controls", "invert_y", invert_y))
	controller_vibration = bool(_config.get_value("controls", "controller_vibration", controller_vibration))
	_load_bindings_from_config()
	_suppress_save = false


func save_settings() -> void:
	if _suppress_save:
		return
	_config.set_value("graphics", "fullscreen", fullscreen)
	_config.set_value("graphics", "window_mode", window_mode)
	_config.set_value("graphics", "vsync", vsync)
	_config.set_value("graphics", "max_fps", max_fps)
	_config.set_value("graphics", "resolution_index", resolution_index)
	_config.set_value("graphics", "render_scale", render_scale)
	_config.set_value("graphics", "anti_aliasing", anti_aliasing)
	_config.set_value("graphics", "shadow_quality", shadow_quality)
	_config.set_value("graphics", "view_distance", view_distance)
	_config.set_value("graphics", "post_processing", post_processing)
	_config.set_value("audio", "master_volume", master_volume)
	_config.set_value("audio", "music_volume", music_volume)
	_config.set_value("audio", "sfx_volume", sfx_volume)
	_config.set_value("audio", "ambient_volume", ambient_volume)
	_config.set_value("audio", "ui_volume", ui_volume)
	_config.set_value("gameplay", "field_of_view", field_of_view)
	_config.set_value("gameplay", "show_loading_tips", show_loading_tips)
	_config.set_value("gameplay", "show_hud_hints", show_hud_hints)
	_config.set_value("gameplay", "camera_shake", camera_shake)
	_config.set_value("gameplay", "show_damage_numbers", show_damage_numbers)
	_config.set_value("gameplay", "auto_loot", auto_loot)
	_config.set_value("gameplay", "auto_save_frequency", auto_save_frequency)
	_config.set_value("general", "language", language)
	_config.set_value("controls", "mouse_sensitivity", mouse_sensitivity)
	_config.set_value("controls", "invert_y", invert_y)
	_config.set_value("controls", "controller_vibration", controller_vibration)
	_store_bindings_to_config()
	_config.save(CONFIG_PATH)


func apply_all() -> void:
	apply_graphics()
	apply_audio()
	apply_gameplay()
	apply_controls()
	apply_language()
	settings_changed.emit(&"all")


func apply_language() -> void:
	var code: String = get_language_code()
	if LocalizationManager:
		LocalizationManager.set_locale(code)
	else:
		TranslationServer.set_locale(code)


func apply_audio() -> void:
	if AudioManager == null:
		return
	AudioManager.set_master_volume(master_volume)
	AudioManager.set_music_volume(music_volume)
	AudioManager.set_sfx_volume(sfx_volume)
	AudioManager.set_ambient_volume(ambient_volume)
	AudioManager.set_ui_volume(ui_volume)


func apply_gameplay() -> void:
	_apply_player_camera()
	_apply_player_look()
	if SaveManager and SaveManager.has_method("apply_auto_save_settings"):
		SaveManager.apply_auto_save_settings()


func apply_controls() -> void:
	_apply_player_look()


func get_auto_save_interval_seconds() -> float:
	return AUTO_SAVE_SECONDS[clampi(auto_save_frequency, 0, AUTO_SAVE_SECONDS.size() - 1)]


func apply_graphics() -> void:
	fullscreen = window_mode == WindowModeSetting.FULLSCREEN
	match window_mode:
		WindowModeSetting.FULLSCREEN:
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
		WindowModeSetting.BORDERLESS:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
			var screen: Vector2i = DisplayServer.screen_get_size()
			DisplayServer.window_set_position(Vector2i.ZERO)
			DisplayServer.window_set_size(screen)
		_:
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			var size: Vector2i = RESOLUTION_PRESETS[clampi(resolution_index, 0, RESOLUTION_PRESETS.size() - 1)]
			DisplayServer.window_set_size(size)
			var screen_size: Vector2i = DisplayServer.screen_get_size()
			DisplayServer.window_set_position((screen_size - size) / 2)
	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED
	)
	Engine.max_fps = maxi(0, max_fps)
	var tree := get_tree()
	if tree != null and tree.root != null:
		tree.root.scaling_3d_scale = clampf(render_scale, 0.5, 2.0)
		_apply_anti_aliasing(tree.root)
	_apply_shadow_quality()
	_apply_view_distance()
	_apply_post_processing()


func get_graphics_snapshot() -> Dictionary:
	return {
		"window_mode": window_mode,
		"fullscreen": fullscreen,
		"vsync": vsync,
		"max_fps": max_fps,
		"resolution_index": resolution_index,
		"render_scale": render_scale,
		"anti_aliasing": anti_aliasing,
		"shadow_quality": shadow_quality,
		"view_distance": view_distance,
		"post_processing": post_processing,
	}


func apply_graphics_snapshot(data: Dictionary, persist: bool = true) -> void:
	window_mode = clampi(int(data.get("window_mode", window_mode)), 0, 2)
	fullscreen = window_mode == WindowModeSetting.FULLSCREEN
	vsync = bool(data.get("vsync", vsync))
	max_fps = int(data.get("max_fps", max_fps))
	resolution_index = clampi(int(data.get("resolution_index", resolution_index)), 0, RESOLUTION_PRESETS.size() - 1)
	render_scale = clampf(float(data.get("render_scale", render_scale)), 0.5, 2.0)
	anti_aliasing = clampi(int(data.get("anti_aliasing", anti_aliasing)), 0, 3)
	shadow_quality = clampi(int(data.get("shadow_quality", shadow_quality)), 0, 4)
	view_distance = clampi(int(data.get("view_distance", view_distance)), 0, 3)
	post_processing = bool(data.get("post_processing", post_processing))
	apply_graphics()
	if persist:
		save_settings()
	settings_changed.emit(&"graphics")


func reset_graphics_defaults() -> void:
	apply_graphics_snapshot({
		"window_mode": WindowModeSetting.WINDOWED,
		"vsync": true,
		"max_fps": 0,
		"resolution_index": 0,
		"render_scale": 1.0,
		"anti_aliasing": AntiAliasingSetting.MSAAx2,
		"shadow_quality": ShadowQualitySetting.HIGH,
		"view_distance": ViewDistanceSetting.FAR,
		"post_processing": true,
	}, true)


func _apply_anti_aliasing(root: Window) -> void:
	var mode := Viewport.MSAA_DISABLED
	match anti_aliasing:
		AntiAliasingSetting.MSAAx2:
			mode = Viewport.MSAA_2X
		AntiAliasingSetting.MSAAx4:
			mode = Viewport.MSAA_4X
		AntiAliasingSetting.MSAAx8:
			mode = Viewport.MSAA_8X
		_:
			mode = Viewport.MSAA_DISABLED
	root.msaa_3d = mode
	root.msaa_2d = mode


func _apply_shadow_quality() -> void:
	var tree := get_tree()
	if tree == null:
		return
	var enabled: bool = shadow_quality > ShadowQualitySetting.OFF
	var max_dist: float = 120.0
	match shadow_quality:
		ShadowQualitySetting.LOW:
			max_dist = 100.0
		ShadowQualitySetting.MEDIUM:
			max_dist = 160.0
		ShadowQualitySetting.HIGH:
			max_dist = 220.0
		ShadowQualitySetting.ULTRA:
			max_dist = 320.0
		_:
			max_dist = 80.0
	for node in tree.get_nodes_in_group("directional_light"):
		if node is DirectionalLight3D:
			_configure_directional_shadow(node as DirectionalLight3D, enabled, max_dist)
	_configure_named_world_lights(enabled, max_dist)


func _configure_named_world_lights(enabled: bool, max_dist: float) -> void:
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return
	for light_name in ["DirectionalLight3D", "MoonLight", "Sun"]:
		var light := tree.current_scene.find_child(light_name, true, false)
		if light is DirectionalLight3D:
			_configure_directional_shadow(light as DirectionalLight3D, enabled, max_dist)


func _configure_directional_shadow(light: DirectionalLight3D, enabled: bool, max_dist: float) -> void:
	# Keep moon without shadows unless it was authored on; only force-disable when quality Off.
	if light.name == "MoonLight" and not light.shadow_enabled and enabled:
		return
	if light.name == "MoonLight" and enabled:
		return
	light.shadow_enabled = enabled
	light.directional_shadow_max_distance = max_dist
	match shadow_quality:
		ShadowQualitySetting.LOW:
			light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		ShadowQualitySetting.MEDIUM, ShadowQualitySetting.HIGH:
			light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		ShadowQualitySetting.ULTRA:
			light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		_:
			pass


func _apply_view_distance() -> void:
	var far_distance: float = 450.0
	match view_distance:
		ViewDistanceSetting.NEAR:
			far_distance = 220.0
		ViewDistanceSetting.MEDIUM:
			far_distance = 400.0
		ViewDistanceSetting.FAR:
			far_distance = 650.0
		ViewDistanceSetting.ULTRA:
			far_distance = 1000.0
	var tree := get_tree()
	if tree == null:
		return
	for node in tree.get_nodes_in_group("player"):
		if "camera" in node and node.camera is Camera3D:
			(node.camera as Camera3D).far = far_distance
		elif node.has_node("CameraPivot/Camera3D"):
			var cam := node.get_node("CameraPivot/Camera3D") as Camera3D
			if cam:
				cam.far = far_distance


func _apply_post_processing() -> void:
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return
	var worlds := tree.current_scene.find_children("*", "WorldEnvironment", true, false)
	for node in worlds:
		var world_env := node as WorldEnvironment
		if world_env == null or world_env.environment == null:
			continue
		var env := world_env.environment
		env.glow_enabled = post_processing
		if post_processing:
			env.glow_intensity = 0.35
			env.glow_bloom = 0.15
			env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		else:
			env.glow_intensity = 0.0
			env.glow_bloom = 0.0


func set_fullscreen(value: bool) -> void:
	window_mode = WindowModeSetting.FULLSCREEN if value else WindowModeSetting.WINDOWED
	fullscreen = value
	apply_graphics()
	save_settings()
	settings_changed.emit(&"graphics")


func set_window_mode(value: int) -> void:
	window_mode = clampi(value, 0, 2)
	fullscreen = window_mode == WindowModeSetting.FULLSCREEN
	apply_graphics()
	save_settings()
	settings_changed.emit(&"graphics")


func set_vsync(value: bool) -> void:
	vsync = value
	apply_graphics()
	save_settings()
	settings_changed.emit(&"graphics")


func set_max_fps(value: int) -> void:
	max_fps = maxi(0, value)
	apply_graphics()
	save_settings()
	settings_changed.emit(&"graphics")


func set_resolution_index(value: int) -> void:
	resolution_index = clampi(value, 0, RESOLUTION_PRESETS.size() - 1)
	apply_graphics()
	save_settings()
	settings_changed.emit(&"graphics")


func set_render_scale(value: float) -> void:
	render_scale = clampf(value, 0.5, 2.0)
	apply_graphics()
	save_settings()
	settings_changed.emit(&"graphics")


func set_anti_aliasing(value: int) -> void:
	anti_aliasing = clampi(value, 0, 3)
	apply_graphics()
	save_settings()
	settings_changed.emit(&"graphics")


func set_shadow_quality(value: int) -> void:
	shadow_quality = clampi(value, 0, 4)
	apply_graphics()
	save_settings()
	settings_changed.emit(&"graphics")


func set_view_distance(value: int) -> void:
	view_distance = clampi(value, 0, 3)
	apply_graphics()
	save_settings()
	settings_changed.emit(&"graphics")


func set_post_processing(value: bool) -> void:
	post_processing = value
	apply_graphics()
	save_settings()
	settings_changed.emit(&"graphics")


func set_master_volume(value: float) -> void:
	master_volume = clampf(value, 0.0, 1.0)
	if AudioManager:
		AudioManager.set_master_volume(master_volume)
	save_settings()
	settings_changed.emit(&"audio")


func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	if AudioManager:
		AudioManager.set_music_volume(music_volume)
	save_settings()
	settings_changed.emit(&"audio")


func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	if AudioManager:
		AudioManager.set_sfx_volume(sfx_volume)
	save_settings()
	settings_changed.emit(&"audio")


func set_ambient_volume(value: float) -> void:
	ambient_volume = clampf(value, 0.0, 1.0)
	if AudioManager:
		AudioManager.set_ambient_volume(ambient_volume)
	save_settings()
	settings_changed.emit(&"audio")


func set_ui_volume(value: float) -> void:
	ui_volume = clampf(value, 0.0, 1.0)
	if AudioManager:
		AudioManager.set_ui_volume(ui_volume)
	save_settings()
	settings_changed.emit(&"audio")


func set_field_of_view(value: float) -> void:
	field_of_view = clampf(value, 60.0, 120.0)
	apply_gameplay()
	save_settings()
	settings_changed.emit(&"gameplay")


func set_show_loading_tips(value: bool) -> void:
	show_loading_tips = value
	save_settings()
	settings_changed.emit(&"gameplay")


func set_show_hud_hints(value: bool) -> void:
	show_hud_hints = value
	save_settings()
	settings_changed.emit(&"gameplay")


func set_camera_shake(value: bool) -> void:
	camera_shake = value
	save_settings()
	settings_changed.emit(&"gameplay")


func set_show_damage_numbers(value: bool) -> void:
	show_damage_numbers = value
	save_settings()
	settings_changed.emit(&"gameplay")


func set_auto_loot(value: bool) -> void:
	auto_loot = value
	save_settings()
	settings_changed.emit(&"gameplay")


func set_auto_save_frequency(value: int) -> void:
	auto_save_frequency = clampi(value, 0, 3)
	if SaveManager and SaveManager.has_method("apply_auto_save_settings"):
		SaveManager.apply_auto_save_settings()
	save_settings()
	settings_changed.emit(&"gameplay")


func set_language(value: int) -> void:
	language = clampi(value, 0, LANGUAGE_CODES.size() - 1)
	apply_language()
	save_settings()
	settings_changed.emit(&"general")


func get_language_code() -> String:
	return LANGUAGE_CODES[clampi(language, 0, LANGUAGE_CODES.size() - 1)]


func set_mouse_sensitivity(value: float) -> void:
	mouse_sensitivity = clampf(value, 0.25, 3.0)
	apply_controls()
	save_settings()
	settings_changed.emit(&"controls")
	settings_changed.emit(&"gameplay")


func set_invert_y(value: bool) -> void:
	invert_y = value
	apply_controls()
	save_settings()
	settings_changed.emit(&"controls")
	settings_changed.emit(&"gameplay")


func set_controller_vibration(value: bool) -> void:
	controller_vibration = value
	save_settings()
	settings_changed.emit(&"controls")


func resolution_label(index: int) -> String:
	var size: Vector2i = RESOLUTION_PRESETS[clampi(index, 0, RESOLUTION_PRESETS.size() - 1)]
	return "%d × %d" % [size.x, size.y]


func action_display_name(action: String) -> String:
	var key: String = String(ACTION_LABELS.get(action, ""))
	if key.is_empty():
		return action.capitalize()
	return tr(key)


func binding_label(action: String) -> String:
	if not InputMap.has_action(action):
		return "—"
	var parts: PackedStringArray = PackedStringArray()
	for event in InputMap.action_get_events(action):
		parts.append(_format_input_event(event))
	if parts.is_empty():
		return tr("CTRL_UNBOUND")
	return ", ".join(parts)


func _format_input_event(event: InputEvent) -> String:
	if event is InputEventKey:
		var key := event as InputEventKey
		var code: Key = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
		return OS.get_keycode_string(code)
	if event is InputEventMouseButton:
		match (event as InputEventMouseButton).button_index:
			MOUSE_BUTTON_LEFT:
				return tr("CTRL_MOUSE_LEFT")
			MOUSE_BUTTON_RIGHT:
				return tr("CTRL_MOUSE_RIGHT")
			MOUSE_BUTTON_MIDDLE:
				return tr("CTRL_MOUSE_MIDDLE")
			MOUSE_BUTTON_XBUTTON1:
				return tr("CTRL_MOUSE_4")
			MOUSE_BUTTON_XBUTTON2:
				return tr("CTRL_MOUSE_5")
			_:
				return event.as_text()
	if event is InputEventJoypadButton:
		return tr("CTRL_PAD_BUTTON") % (event as InputEventJoypadButton).button_index
	return event.as_text()


func rebind_action(action: String, event: InputEvent) -> void:
	if not InputMap.has_action(action) or event == null:
		return
	var stored: InputEvent = event.duplicate()
	# Keep only one binding per action for clarity in the controls menu.
	InputMap.action_erase_events(action)
	# Clear the same key/button from other rebindable actions to avoid conflicts.
	for other in REBINDABLE_ACTIONS:
		if other == action or not InputMap.has_action(other):
			continue
		for existing in InputMap.action_get_events(other):
			if existing.is_match(stored, true):
				InputMap.action_erase_event(other, existing)
	InputMap.action_add_event(action, stored)
	save_settings()
	settings_changed.emit(&"controls")


func reset_bindings_to_defaults() -> void:
	for action in REBINDABLE_ACTIONS:
		if not _default_action_events.has(action):
			continue
		InputMap.action_erase_events(action)
		for event in _default_action_events[action]:
			if event is InputEvent:
				InputMap.action_add_event(action, (event as InputEvent).duplicate())
	save_settings()
	settings_changed.emit(&"controls")


func _capture_default_bindings() -> void:
	_default_action_events.clear()
	for action in REBINDABLE_ACTIONS:
		if not InputMap.has_action(action):
			continue
		var copies: Array = []
		for event in InputMap.action_get_events(action):
			copies.append(event.duplicate())
		_default_action_events[action] = copies


func _store_bindings_to_config() -> void:
	for action in REBINDABLE_ACTIONS:
		if not InputMap.has_action(action):
			continue
		var encoded: Array = []
		for event in InputMap.action_get_events(action):
			encoded.append(var_to_str(event))
		_config.set_value("bindings", action, encoded)


func _load_bindings_from_config() -> void:
	if not _config.has_section("bindings"):
		return
	for action in REBINDABLE_ACTIONS:
		if not InputMap.has_action(action):
			continue
		if not _config.has_section_key("bindings", action):
			continue
		var encoded: Variant = _config.get_value("bindings", action, [])
		if typeof(encoded) != TYPE_ARRAY:
			continue
		InputMap.action_erase_events(action)
		for entry in encoded:
			var parsed: Variant = str_to_var(str(entry))
			if parsed is InputEvent:
				InputMap.action_add_event(action, parsed as InputEvent)


func _apply_player_camera() -> void:
	var tree := get_tree()
	if tree == null:
		return
	for node in tree.get_nodes_in_group("player"):
		if "camera" in node and node.camera is Camera3D:
			(node.camera as Camera3D).fov = field_of_view
		elif node.has_node("CameraPivot/Camera3D"):
			var cam := node.get_node("CameraPivot/Camera3D") as Camera3D
			if cam:
				cam.fov = field_of_view


func _apply_player_look() -> void:
	var tree := get_tree()
	if tree == null:
		return
	for node in tree.get_nodes_in_group("player"):
		if node.has_method("apply_look_settings"):
			node.call("apply_look_settings", mouse_sensitivity, invert_y)
