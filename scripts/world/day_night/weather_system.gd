class_name WeatherSystem
extends Node
## Dynamic weather: Clear / Rain / Storm / Fog.
## Smoothly lerps WeatherInfluence into DayNightCycle, drives particles + ambient audio.

enum WeatherType { CLEAR, RAIN, STORM, FOG }

const _Influence := preload("res://scripts/world/day_night/weather_influence.gd")
const _ConfigScript := preload("res://scripts/world/day_night/weather_config.gd")
const _Particles := preload("res://scripts/world/day_night/weather_particles.gd")

signal weather_type_changed(weather_type: StringName)
signal transition_finished(weather_type: StringName)

@export var config: Resource
@export var day_night_path: NodePath = NodePath("../DayNightCycle")
@export var enabled: bool = true
@export var start_weather: WeatherType = WeatherType.CLEAR

var current_type: WeatherType = WeatherType.CLEAR
var target_type: WeatherType = WeatherType.CLEAR

var _day_night: Node
var _player: Node3D
var _fx_root: Node3D
var _rain: GPUParticles3D
var _storm_rain: GPUParticles3D
var _fog: GPUParticles3D
var _mist: GPUParticles3D
var _from: Resource
var _to: Resource
var _blended: Resource
var _blend: float = 1.0
var _transitioning: bool = false
var _hold_left: float = 120.0
var _lightning_cd: float = 8.0
var _lightning_flash_left: float = 0.0
var _period: StringName = &"day"
var _audio_weather: StringName = &"clear"


func _ready() -> void:
	if config == null:
		config = _ConfigScript.new()
	_from = _preset(WeatherType.CLEAR)
	_to = _preset(start_weather)
	_blended = _Influence.clear()
	current_type = start_weather
	target_type = start_weather
	_blend = 1.0
	call_deferred("_bind")
	add_to_group("weather_system")


func _bind() -> void:
	_day_night = get_node_or_null(day_night_path)
	if _day_night == null:
		_day_night = get_tree().get_first_node_in_group("day_night_cycle")
	_ensure_fx_root()
	_build_particles()
	EventBus.player_spawned.connect(_on_player_spawned)
	EventBus.day_night_period_changed.connect(_on_period_changed)
	var existing := get_tree().get_first_node_in_group("player")
	if existing is Node3D:
		_player = existing as Node3D
	_hold_left = _roll_duration()
	_apply_blended(true)
	_sync_audio(true)
	weather_type_changed.emit(get_weather_name())
	EventBus.weather_type_changed.emit(get_weather_name())


func _process(delta: float) -> void:
	if not enabled:
		return
	if GameManager != null:
		if GameManager.current_state == GameManager.GameState.PAUSED:
			return
		if GameManager.current_state == GameManager.GameState.GAME_OVER:
			return
	_follow_player()
	_update_transition(delta)
	_update_particles()
	_update_lightning(delta)
	if bool(config.auto_cycle) and not _transitioning:
		_hold_left -= delta
		if _hold_left <= 0.0:
			set_weather_type(_pick_next_weather(), false)


func set_weather_type(type: WeatherType, instant: bool = false) -> void:
	if not enabled:
		return
	if type == target_type and (_blend >= 0.999 or instant):
		return
	_from = _blended.duplicate(true) if _blended != null else _preset(current_type)
	_to = _preset(type)
	target_type = type
	if instant:
		_blend = 1.0
		_transitioning = false
		current_type = type
		_apply_blended(true)
		_sync_audio(true)
		_hold_left = _roll_duration()
		weather_type_changed.emit(get_weather_name())
		EventBus.weather_type_changed.emit(get_weather_name())
		transition_finished.emit(get_weather_name())
		return
	_blend = 0.0
	_transitioning = true
	weather_type_changed.emit(get_weather_name_for(type))
	EventBus.weather_type_changed.emit(get_weather_name_for(type))


## Back-compat helpers / debug.
func apply_clear() -> void:
	set_weather_type(WeatherType.CLEAR)


func apply_rain() -> void:
	set_weather_type(WeatherType.RAIN)


func apply_storm() -> void:
	set_weather_type(WeatherType.STORM)


func apply_foggy() -> void:
	set_weather_type(WeatherType.FOG)


func apply_overcast() -> void:
	set_weather_type(WeatherType.RAIN)


func set_weather(influence: Resource) -> void:
	## Direct influence injection (advanced / tests). Prefer set_weather_type().
	_blended = influence if influence != null else _Influence.clear()
	_push_to_day_night()
	EventBus.weather_changed.emit(_blended)


func clear_weather() -> void:
	set_weather_type(WeatherType.CLEAR, true)


func get_weather() -> Resource:
	return _blended


func get_weather_name() -> StringName:
	return get_weather_name_for(current_type if _blend >= 0.5 else target_type)


func get_weather_name_for(type: WeatherType) -> StringName:
	match type:
		WeatherType.RAIN:
			return &"rain"
		WeatherType.STORM:
			return &"storm"
		WeatherType.FOG:
			return &"fog"
		_:
			return &"clear"


func is_precipitating() -> bool:
	return float(_blended.rain_intensity) > 0.15 if _blended != null else false


func _update_transition(delta: float) -> void:
	if not _transitioning:
		_apply_blended(false)
		return
	var dur: float = maxf(float(config.transition_seconds), 0.5)
	_blend = minf(1.0, _blend + delta / dur)
	_apply_blended(false)
	_sync_audio(false)
	if _blend >= 1.0:
		_transitioning = false
		current_type = target_type
		_hold_left = _roll_duration()
		transition_finished.emit(get_weather_name())


func _apply_blended(force_audio: bool) -> void:
	_blended = _Influence.lerp_influence(_from, _to, _blend)
	if _lightning_flash_left > 0.0 and _blended != null:
		_blended.ambient_energy_mult = float(_blended.ambient_energy_mult) * 1.85
		_blended.sun_energy_mult = float(_blended.sun_energy_mult) * 1.35
		_blended.sky_color_tint = (Color(_blended.sky_color_tint) as Color).lerp(Color(0.95, 0.95, 1.0), 0.55)
	_push_to_day_night()
	EventBus.weather_changed.emit(_blended)
	if force_audio:
		_sync_audio(true)


func _push_to_day_night() -> void:
	if _day_night != null and _day_night.has_method("set_weather"):
		_day_night.call("set_weather", _blended)


func _preset(type: WeatherType) -> Resource:
	var w: Resource = _Influence.new()
	match type:
		WeatherType.CLEAR:
			pass
		WeatherType.RAIN:
			w.sun_energy_mult = 0.55
			w.moon_energy_mult = 0.75
			w.ambient_energy_mult = 0.82
			w.sun_color_tint = Color(0.85, 0.88, 0.95)
			w.ambient_color_tint = Color(0.8, 0.85, 0.92)
			w.sky_color_tint = Color(0.72, 0.76, 0.82)
			w.fog_color_tint = Color(0.78, 0.82, 0.88)
			w.fog_density_mult = 1.55
			w.fog_density_add = 0.0015
			w.rain_intensity = 0.85
			w.fog_intensity = 0.2
			w.wind_intensity = 0.35
			w.time_scale_mult = 1.0
		WeatherType.STORM:
			w.sun_energy_mult = 0.28
			w.moon_energy_mult = 0.55
			w.ambient_energy_mult = 0.62
			w.sun_color_tint = Color(0.7, 0.74, 0.85)
			w.ambient_color_tint = Color(0.65, 0.7, 0.82)
			w.sky_color_tint = Color(0.45, 0.48, 0.58)
			w.fog_color_tint = Color(0.55, 0.58, 0.65)
			w.fog_density_mult = 2.1
			w.fog_density_add = 0.0035
			w.rain_intensity = 1.0
			w.fog_intensity = 0.35
			w.storm_intensity = 1.0
			w.wind_intensity = 1.0
			w.time_scale_mult = 0.95
		WeatherType.FOG:
			w.sun_energy_mult = 0.4
			w.moon_energy_mult = 0.65
			w.ambient_energy_mult = 0.72
			w.sun_color_tint = Color(0.9, 0.92, 0.95)
			w.ambient_color_tint = Color(0.85, 0.88, 0.9)
			w.sky_color_tint = Color(0.78, 0.8, 0.82)
			w.fog_color_tint = Color(0.82, 0.85, 0.88)
			w.fog_density_mult = 2.6
			w.fog_density_add = 0.005
			w.fog_intensity = 1.0
			w.wind_intensity = 0.25
			w.rain_intensity = 0.0
			w.time_scale_mult = 0.9
	return w


func _pick_next_weather() -> WeatherType:
	var weights := {
		WeatherType.CLEAR: float(config.weight_clear),
		WeatherType.RAIN: float(config.weight_rain),
		WeatherType.STORM: float(config.weight_storm),
		WeatherType.FOG: float(config.weight_fog),
	}
	match String(_period):
		"dawn":
			weights[WeatherType.FOG] = float(weights[WeatherType.FOG]) + float(config.dawn_fog_bonus)
		"dusk":
			weights[WeatherType.FOG] = float(weights[WeatherType.FOG]) + float(config.dusk_fog_bonus)
		"day":
			weights[WeatherType.RAIN] = float(weights[WeatherType.RAIN]) + float(config.day_rain_bonus)
		"night":
			weights[WeatherType.STORM] = float(weights[WeatherType.STORM]) + float(config.night_storm_bonus)
			weights[WeatherType.CLEAR] = float(weights[WeatherType.CLEAR]) + float(config.night_clear_bonus)
	# Avoid immediately repeating the same weather when alternatives exist.
	if float(weights.get(current_type, 0.0)) > 0.0:
		weights[current_type] = maxf(0.15, float(weights[current_type]) * 0.35)
	var total := 0.0
	for k in weights.keys():
		total += maxf(0.0, float(weights[k]))
	if total <= 0.0:
		return WeatherType.CLEAR
	var roll := randf() * total
	var acc := 0.0
	for k in weights.keys():
		acc += maxf(0.0, float(weights[k]))
		if roll <= acc:
			return k as WeatherType
	return WeatherType.CLEAR


func _roll_duration() -> float:
	var a: float = float(config.min_duration_seconds)
	var b: float = float(config.max_duration_seconds)
	if b < a:
		var tmp := a
		a = b
		b = tmp
	return randf_range(a, b)


func _ensure_fx_root() -> void:
	if _fx_root != null and is_instance_valid(_fx_root):
		return
	var parent: Node = _day_night.get_parent() if _day_night != null else get_parent()
	if parent == null:
		parent = self
	_fx_root = Node3D.new()
	_fx_root.name = "WeatherFx"
	parent.add_child(_fx_root)


func _build_particles() -> void:
	if _fx_root == null:
		return
	_rain = _Particles.make_rain(int(config.rain_amount), false)
	_storm_rain = _Particles.make_rain(int(config.storm_rain_amount), true)
	_fog = _Particles.make_fog(int(config.fog_amount))
	_mist = _Particles.make_mist_wind(12)
	_fx_root.add_child(_rain)
	_fx_root.add_child(_storm_rain)
	_fx_root.add_child(_fog)
	_fx_root.add_child(_mist)
	_rain.position = Vector3(0, 10, 0)
	_storm_rain.position = Vector3(0, 11, 0)
	_fog.position = Vector3(0, 1.2, 0)
	_mist.position = Vector3(0, 1.5, 0)


func _follow_player() -> void:
	if _fx_root == null or _player == null or not is_instance_valid(_player):
		return
	_fx_root.global_position = _fx_root.global_position.lerp(_player.global_position, 0.2)


func _update_particles() -> void:
	if _blended == null:
		return
	var rain_i := float(_blended.rain_intensity)
	var fog_i := float(_blended.fog_intensity)
	var storm_i := float(_blended.storm_intensity)
	var wind_i := float(_blended.wind_intensity)
	_set_particle_rate(_rain, rain_i * (1.0 - storm_i * 0.85), int(config.rain_amount))
	_set_particle_rate(_storm_rain, rain_i * storm_i, int(config.storm_rain_amount))
	_set_particle_rate(_fog, fog_i, int(config.fog_amount))
	_set_particle_rate(_mist, maxf(wind_i * 0.6, fog_i * 0.35), 12)


func _set_particle_rate(p: GPUParticles3D, intensity: float, base_amount: int) -> void:
	if p == null:
		return
	var on := intensity > 0.04
	p.emitting = on
	if on:
		p.amount = maxi(4, int(round(float(base_amount) * clampf(intensity, 0.05, 1.0))))
		p.visibility_aabb = AABB(
			Vector3(-float(config.particle_follow_radius), -8, -float(config.particle_follow_radius)),
			Vector3(float(config.particle_follow_radius) * 2.0, 28, float(config.particle_follow_radius) * 2.0)
		)


func _update_lightning(delta: float) -> void:
	if _lightning_flash_left > 0.0:
		_lightning_flash_left = maxf(0.0, _lightning_flash_left - delta)
	var storm_i := float(_blended.storm_intensity) if _blended != null else 0.0
	if storm_i < 0.35:
		return
	_lightning_cd -= delta
	if _lightning_cd > 0.0:
		return
	_lightning_cd = randf_range(float(config.storm_lightning_min_gap), float(config.storm_lightning_max_gap))
	_lightning_flash_left = float(config.lightning_flash_seconds)
	if AudioManager != null:
		AudioManager.play_sfx_id(&"weather_thunder")
	_apply_blended(false)


func _sync_audio(force: bool) -> void:
	if AudioManager == null or not AudioManager.has_method("set_weather_audio"):
		return
	var name := get_weather_name_for(target_type if _blend > 0.45 else current_type)
	# During blend, pick the louder weather for beds.
	var rain_i := float(_blended.rain_intensity) if _blended != null else 0.0
	var fog_i := float(_blended.fog_intensity) if _blended != null else 0.0
	var storm_i := float(_blended.storm_intensity) if _blended != null else 0.0
	if storm_i > 0.45:
		name = &"storm"
	elif rain_i > 0.45:
		name = &"rain"
	elif fog_i > 0.45:
		name = &"fog"
	else:
		name = &"clear"
	if not force and name == _audio_weather:
		return
	_audio_weather = name
	AudioManager.call("set_weather_audio", name)


func _on_player_spawned(player: Node) -> void:
	if player is Node3D:
		_player = player as Node3D


func _on_period_changed(period: StringName, _hour: float) -> void:
	_period = period
