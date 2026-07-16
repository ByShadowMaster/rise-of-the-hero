class_name DayNightCycle
extends Node
## Drives sun/moon motion and blends ambient, fog, and sky across the day.
## Weather systems can call set_weather() without replacing this controller.

signal time_changed(hour: float, normalized: float)
signal period_changed(period: StringName)
signal sunrise_reached
signal sunset_reached

enum Period { NIGHT, DAWN, DAY, DUSK }

const _ConfigScript := preload("res://scripts/world/day_night/day_night_config.gd")
const _WeatherScript := preload("res://scripts/world/day_night/weather_influence.gd")
const _SkyShader := preload("res://shaders/day_night_sky_blend.gdshader")

const _DEFAULT_DAY := "res://assets/kenney_skyboxes/Skyboxes/skybox-day.png"
const _DEFAULT_MORNING := "res://assets/kenney_skyboxes/Skyboxes/skybox-morning.png"
const _DEFAULT_NIGHT := "res://assets/kenney_skyboxes/Skyboxes/skybox-night.png"
const _DEFAULT_ALIEN := "res://assets/kenney_skyboxes/Skyboxes/skybox-alien.png"
const _DEFAULT_SPACE := "res://assets/kenney_skyboxes/Skyboxes/skybox-space.png"

@export var config: Resource
@export var sun_light_path: NodePath = NodePath("../DirectionalLight3D")
@export var moon_light_path: NodePath = NodePath("../MoonLight")
@export var world_environment_path: NodePath = NodePath("../WorldEnvironment")
@export var enabled: bool = true
@export var debug_freeze: bool = false

## Current hour in [0, 24).
var time_of_day: float = 8.0
var current_period: Period = Period.DAY

## Zone fog multipliers from EnvironmentVfx (density mult + color tint).
var zone_fog_density_mult: float = 1.0
var zone_fog_color_tint: Color = Color(1, 1, 1, 1)
## "" | "alien" | "space" — optional zone sky override.
var zone_sky_override: StringName = &""

var _sun: DirectionalLight3D
var _moon: DirectionalLight3D
var _env: Environment
var _weather: Resource
var _night_lights: Array[Light3D] = []
var _last_emitted_period: Period = Period.DAY
var _crossed_sunrise: bool = false
var _crossed_sunset: bool = false
var _bus_emit_accum: float = 0.0
var _last_bus_hour: float = -999.0
var _sky: Sky
var _sky_mat: ShaderMaterial
var _tex_day: Texture2D
var _tex_morning: Texture2D
var _tex_night: Texture2D
var _tex_alien: Texture2D
var _tex_space: Texture2D


func _ready() -> void:
	if config == null:
		config = _ConfigScript.new()
	if _weather == null:
		_weather = _WeatherScript.clear()
	time_of_day = float(config.start_hour)
	call_deferred("_bind")


func _bind() -> void:
	_sun = get_node_or_null(sun_light_path) as DirectionalLight3D
	_moon = get_node_or_null(moon_light_path) as DirectionalLight3D
	var we := get_node_or_null(world_environment_path) as WorldEnvironment
	if we != null:
		_env = we.environment
	_load_skybox_textures()
	_setup_sky()
	_collect_night_lights()
	_apply_visuals(true)
	add_to_group("day_night_cycle")


func _process(delta: float) -> void:
	if not enabled or config == null or debug_freeze:
		return
	if config.pause_when_game_paused and GameManager != null:
		if GameManager.current_state == GameManager.GameState.PAUSED:
			return
		if GameManager.current_state == GameManager.GameState.GAME_OVER:
			return
	var weather_scale := 1.0
	if _weather != null:
		weather_scale = float(_weather.time_scale_mult)
	var hours_per_second := 24.0 / maxf(float(config.day_length_seconds), 1.0)
	var prev := time_of_day
	time_of_day = fposmod(time_of_day + delta * hours_per_second * weather_scale, 24.0)
	_detect_transitions(prev, time_of_day)
	_bus_emit_accum += delta
	_apply_visuals(false)


func set_time_of_day(hour: float) -> void:
	time_of_day = fposmod(hour, 24.0)
	_crossed_sunrise = false
	_crossed_sunset = false
	_apply_visuals(true)


func set_weather(influence: Resource) -> void:
	_weather = influence if influence != null else _WeatherScript.clear()
	_apply_visuals(false)


func clear_weather() -> void:
	set_weather(null)


func get_weather() -> Resource:
	return _weather


func get_normalized_time() -> float:
	return time_of_day / 24.0


func get_period_name() -> StringName:
	match current_period:
		Period.DAWN:
			return &"dawn"
		Period.DAY:
			return &"day"
		Period.DUSK:
			return &"dusk"
		_:
			return &"night"


func is_night() -> bool:
	return current_period == Period.NIGHT


func set_zone_atmosphere(
	fog_density_mult: float,
	fog_color_tint: Color = Color.WHITE,
	sky_override: StringName = &""
) -> void:
	zone_fog_density_mult = maxf(fog_density_mult, 0.05)
	zone_fog_color_tint = fog_color_tint
	zone_sky_override = sky_override
	_apply_visuals(false)


func refresh_night_lights() -> void:
	_collect_night_lights()
	_apply_visuals(false)


func _collect_night_lights() -> void:
	_night_lights.clear()
	var tree := get_tree()
	if tree == null:
		return
	for node in tree.get_nodes_in_group("night_light"):
		if node is Light3D:
			_night_lights.append(node as Light3D)


func _detect_transitions(prev: float, now: float) -> void:
	var rise: float = float(config.sunrise_hour)
	var set_h: float = float(config.sunset_hour)
	if _crossed_hour(prev, now, rise) and not _crossed_sunrise:
		_crossed_sunrise = true
		_crossed_sunset = false
		sunrise_reached.emit()
		EventBus.day_night_sunrise.emit()
	if _crossed_hour(prev, now, set_h) and not _crossed_sunset:
		_crossed_sunset = true
		_crossed_sunrise = false
		sunset_reached.emit()
		EventBus.day_night_sunset.emit()


func _crossed_hour(prev: float, now: float, hour: float) -> bool:
	if prev <= now:
		return prev < hour and now >= hour
	# Wrapped past midnight.
	return prev < hour or now >= hour


func _apply_visuals(force_period_signal: bool) -> void:
	if config == null:
		return
	var sample := _sample_palette(time_of_day)
	current_period = sample.period as Period
	if force_period_signal or current_period != _last_emitted_period:
		_last_emitted_period = current_period
		period_changed.emit(get_period_name())
		EventBus.day_night_period_changed.emit(get_period_name(), time_of_day)

	_update_celestial_bodies(sample)
	_update_environment(sample)
	_update_night_lights(float(sample.night_factor))
	time_changed.emit(time_of_day, get_normalized_time())
	if force_period_signal or _bus_emit_accum >= 0.25 or absf(time_of_day - _last_bus_hour) >= 0.05:
		_bus_emit_accum = 0.0
		_last_bus_hour = time_of_day
		EventBus.time_of_day_changed.emit(time_of_day, get_period_name())


func _sample_palette(hour: float) -> Dictionary:
	var rise: float = float(config.sunrise_hour)
	var set_h: float = float(config.sunset_hour)
	var dawn_len: float = maxf(float(config.dawn_duration_hours), 0.1)
	var dusk_len: float = maxf(float(config.dusk_duration_hours), 0.1)
	var dawn_start: float = rise - dawn_len * 0.5
	var dawn_end: float = rise + dawn_len * 0.5
	var dusk_start: float = set_h - dusk_len * 0.5
	var dusk_end: float = set_h + dusk_len * 0.5

	var period := Period.DAY
	var sun_color: Color = config.sun_day_color
	var sun_energy: float = float(config.sun_day_energy)
	var moon_energy: float = float(config.moon_day_energy)
	var ambient_color: Color = config.ambient_day_color
	var ambient_energy: float = float(config.ambient_day_energy)
	var sky: Color = config.sky_day_color
	var fog_color: Color = config.fog_day_color
	var fog_density: float = float(config.fog_day_density)
	var fog_sky: float = float(config.fog_sky_affect_day)
	var night_factor := 0.0

	if _in_window(hour, dawn_start, dawn_end):
		period = Period.DAWN
		var t := _window_t(hour, dawn_start, dawn_end)
		# 0 = night -> 0.5 = sunrise peak -> 1 = day
		var warm := 1.0 - absf(t * 2.0 - 1.0)
		sun_color = (config.sun_dawn_color as Color).lerp(config.sun_day_color, t)
		sun_color = sun_color.lerp(config.sun_dawn_color, warm * 0.55)
		sun_energy = lerpf(float(config.sun_night_energy), float(config.sun_day_energy), t)
		sun_energy = lerpf(sun_energy, float(config.sun_dawn_energy), warm)
		moon_energy = lerpf(float(config.moon_night_energy), float(config.moon_day_energy), t)
		ambient_color = (config.ambient_night_color as Color).lerp(config.ambient_day_color, t).lerp(config.ambient_dawn_color, warm)
		ambient_energy = lerpf(float(config.ambient_night_energy), float(config.ambient_day_energy), t)
		ambient_energy = lerpf(ambient_energy, float(config.ambient_dawn_energy), warm * 0.5)
		sky = (config.sky_night_color as Color).lerp(config.sky_day_color, t).lerp(config.sky_dawn_color, warm)
		fog_color = (config.fog_night_color as Color).lerp(config.fog_day_color, t).lerp(config.fog_dawn_color, warm)
		fog_density = lerpf(float(config.fog_night_density), float(config.fog_day_density), t)
		fog_density = lerpf(fog_density, float(config.fog_dawn_density), warm * 0.5)
		fog_sky = lerpf(float(config.fog_sky_affect_night), float(config.fog_sky_affect_day), t)
		night_factor = 1.0 - t
	elif _in_window(hour, dusk_start, dusk_end):
		period = Period.DUSK
		var t2 := _window_t(hour, dusk_start, dusk_end)
		var warm2 := 1.0 - absf(t2 * 2.0 - 1.0)
		sun_color = (config.sun_day_color as Color).lerp(config.sun_dusk_color, clampf(t2 * 1.4, 0.0, 1.0))
		sun_color = sun_color.lerp(Color(0.35, 0.25, 0.55), maxf(t2 - 0.55, 0.0) * 1.2)
		sun_energy = lerpf(float(config.sun_day_energy), float(config.sun_night_energy), t2)
		sun_energy = lerpf(sun_energy, float(config.sun_dusk_energy), warm2)
		moon_energy = lerpf(float(config.moon_day_energy), float(config.moon_night_energy), t2)
		ambient_color = (config.ambient_day_color as Color).lerp(config.ambient_night_color, t2).lerp(config.ambient_dusk_color, warm2)
		ambient_energy = lerpf(float(config.ambient_day_energy), float(config.ambient_night_energy), t2)
		ambient_energy = lerpf(ambient_energy, float(config.ambient_dusk_energy), warm2 * 0.5)
		sky = (config.sky_day_color as Color).lerp(config.sky_night_color, t2).lerp(config.sky_dusk_color, warm2)
		fog_color = (config.fog_day_color as Color).lerp(config.fog_night_color, t2).lerp(config.fog_dusk_color, warm2)
		fog_density = lerpf(float(config.fog_day_density), float(config.fog_night_density), t2)
		fog_density = lerpf(fog_density, float(config.fog_dusk_density), warm2 * 0.5)
		fog_sky = lerpf(float(config.fog_sky_affect_day), float(config.fog_sky_affect_night), t2)
		night_factor = t2
	elif _is_night_hour(hour, dusk_end, dawn_start):
		period = Period.NIGHT
		sun_color = (config.sun_dusk_color as Color).lerp(config.moon_color, 0.35)
		sun_energy = float(config.sun_night_energy)
		moon_energy = float(config.moon_night_energy)
		ambient_color = config.ambient_night_color
		ambient_energy = float(config.ambient_night_energy)
		sky = config.sky_night_color
		fog_color = config.fog_night_color
		fog_density = float(config.fog_night_density)
		fog_sky = float(config.fog_sky_affect_night)
		night_factor = 1.0
	else:
		period = Period.DAY
		night_factor = 0.0

	return {
		"period": period,
		"sun_color": sun_color,
		"sun_energy": sun_energy,
		"moon_energy": moon_energy,
		"ambient_color": ambient_color,
		"ambient_energy": ambient_energy,
		"sky": sky,
		"fog_color": fog_color,
		"fog_density": fog_density,
		"fog_sky": fog_sky,
		"night_factor": night_factor,
	}


func _update_celestial_bodies(sample: Dictionary) -> void:
	var weather: Resource = _weather if _weather != null else _WeatherScript.clear()
	var sun_dir := _celestial_direction(
		time_of_day,
		float(config.sunrise_hour),
		float(config.sunset_hour),
		float(config.sun_max_elevation_deg)
	)
	var moon_hour := fposmod(time_of_day + 12.0, 24.0)
	var moon_dir := _celestial_direction(
		moon_hour,
		float(config.sunrise_hour),
		float(config.sunset_hour),
		float(config.moon_max_elevation_deg)
	)

	if _sun != null:
		_sun.visible = true
		# DirectionalLight shines along -Z; aim -Z opposite the sky position so light comes from the sun.
		_orient_light(_sun, sun_dir)
		_sun.light_color = (sample.sun_color as Color) * weather.sun_color_tint
		_sun.light_energy = float(sample.sun_energy) * float(weather.sun_energy_mult)
		_sun.shadow_enabled = float(sample.sun_energy) > 0.05

	if _moon != null:
		_moon.visible = true
		_orient_light(_moon, moon_dir)
		_moon.light_color = (config.moon_color as Color) * weather.moon_color_tint
		_moon.light_energy = float(sample.moon_energy) * float(weather.moon_energy_mult)
		_moon.shadow_enabled = float(sample.moon_energy) > 0.08


func _orient_light(light: DirectionalLight3D, sky_dir: Vector3) -> void:
	var dir := sky_dir.normalized()
	if dir.length_squared() < 0.0001:
		return
	var target := light.global_position - dir
	if absf(dir.dot(Vector3.UP)) > 0.98:
		light.look_at(target, Vector3.FORWARD)
	else:
		light.look_at(target, Vector3.UP)


func _update_environment(sample: Dictionary) -> void:
	if _env == null:
		return
	var weather: Resource = _weather if _weather != null else _WeatherScript.clear()
	var use_boxes := bool(config.use_skyboxes) and _sky != null and _sky_mat != null
	if use_boxes:
		_env.background_mode = Environment.BG_SKY
		_env.sky = _sky
		_apply_skybox_blend(sample, weather)
	else:
		_env.background_mode = Environment.BG_COLOR
		_env.background_color = (sample.sky as Color) * weather.sky_color_tint
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = (sample.ambient_color as Color) * weather.ambient_color_tint
	_env.ambient_light_energy = float(sample.ambient_energy) * float(weather.ambient_energy_mult)
	_env.fog_enabled = true
	_env.fog_light_color = (sample.fog_color as Color) * weather.fog_color_tint * zone_fog_color_tint
	_env.fog_density = maxf(
		0.0,
		float(sample.fog_density) * float(weather.fog_density_mult) * zone_fog_density_mult + float(weather.fog_density_add)
	)
	_env.fog_sky_affect = float(sample.fog_sky)


func _load_skybox_textures() -> void:
	_tex_day = _resolve_tex(config.get("skybox_day") if config else null, _DEFAULT_DAY)
	_tex_morning = _resolve_tex(config.get("skybox_morning") if config else null, _DEFAULT_MORNING)
	_tex_night = _resolve_tex(config.get("skybox_night") if config else null, _DEFAULT_NIGHT)
	_tex_alien = _resolve_tex(config.get("skybox_alien") if config else null, _DEFAULT_ALIEN)
	_tex_space = _resolve_tex(config.get("skybox_space") if config else null, _DEFAULT_SPACE)


func _resolve_tex(from_config: Variant, fallback_path: String) -> Texture2D:
	if from_config is Texture2D:
		return from_config as Texture2D
	if ResourceLoader.exists(fallback_path):
		return load(fallback_path) as Texture2D
	return null


func _setup_sky() -> void:
	if config == null or not bool(config.use_skyboxes):
		return
	if _tex_day == null or _tex_morning == null or _tex_night == null:
		push_warning("DayNightCycle: Kenney skyboxes missing; falling back to solid sky colors.")
		return
	_sky_mat = ShaderMaterial.new()
	_sky_mat.shader = _SkyShader
	_sky_mat.set_shader_parameter("panorama_a", _tex_day)
	_sky_mat.set_shader_parameter("panorama_b", _tex_day)
	_sky_mat.set_shader_parameter("blend_factor", 0.0)
	_sky_mat.set_shader_parameter("tint_color", Color.WHITE)
	_sky_mat.set_shader_parameter("energy", 1.0)
	_sky = Sky.new()
	_sky.sky_material = _sky_mat
	_sky.process_mode = Sky.PROCESS_MODE_REALTIME
	_sky.radiance_size = Sky.RADIANCE_SIZE_256


func _apply_skybox_blend(sample: Dictionary, weather: Resource) -> void:
	if _sky_mat == null:
		return
	var period: Period = sample.period as Period
	var a: Texture2D = _tex_day
	var b: Texture2D = _tex_day
	var blend := 0.0
	var tint: Color = config.skybox_tint_day
	var energy: float = float(config.skybox_energy_day)
	var night_factor := float(sample.night_factor)

	match period:
		Period.DAWN:
			a = _tex_night
			b = _tex_morning
			blend = 1.0 - night_factor
			# Second half of dawn eases morning -> day.
			if blend > 0.55 and _tex_day != null:
				a = _tex_morning
				b = _tex_day
				blend = (blend - 0.55) / 0.45
			tint = (config.skybox_tint_night as Color).lerp(config.skybox_tint_dawn, 1.0 - night_factor)
			energy = lerpf(float(config.skybox_energy_night), float(config.skybox_energy_dawn), 1.0 - night_factor)
		Period.DUSK:
			a = _tex_day
			b = _tex_morning
			blend = clampf(night_factor * 1.35, 0.0, 1.0)
			if night_factor > 0.55:
				a = _tex_morning
				b = _tex_night
				blend = (night_factor - 0.55) / 0.45
			tint = (config.skybox_tint_day as Color).lerp(config.skybox_tint_dusk, night_factor)
			energy = lerpf(float(config.skybox_energy_day), float(config.skybox_energy_dusk), night_factor)
		Period.NIGHT:
			a = _tex_night
			b = _tex_night
			blend = 0.0
			tint = config.skybox_tint_night
			energy = float(config.skybox_energy_night)
		_:
			a = _tex_day
			b = _tex_day
			blend = 0.0
			tint = config.skybox_tint_day
			energy = float(config.skybox_energy_day)

	# Zone / story overrides.
	match String(zone_sky_override):
		"alien":
			if _tex_alien != null:
				a = _tex_alien
				b = _tex_alien
				blend = 0.0
				tint = tint.lerp(Color(1.1, 0.75, 1.05), 0.35)
		"space":
			if _tex_space != null:
				a = _tex_space
				b = _tex_space
				blend = 0.0

	var sky_tint: Color = tint * (weather.sky_color_tint as Color)
	_sky_mat.set_shader_parameter("panorama_a", a)
	_sky_mat.set_shader_parameter("panorama_b", b)
	_sky_mat.set_shader_parameter("blend_factor", clampf(blend, 0.0, 1.0))
	_sky_mat.set_shader_parameter("tint_color", Vector3(sky_tint.r, sky_tint.g, sky_tint.b))
	_sky_mat.set_shader_parameter("energy", energy)


func _update_night_lights(night_factor: float) -> void:
	if config == null:
		return
	var energy := lerpf(
		float(config.night_light_energy_day),
		float(config.night_light_energy_night),
		clampf(night_factor, 0.0, 1.0)
	)
	for light in _night_lights:
		if light != null and is_instance_valid(light):
			light.light_energy = energy


func _celestial_direction(hour: float, rise: float, set_h: float, max_elev_deg: float) -> Vector3:
	## Maps daylight hours to an arc from east (-X) to west (+X), elevation peaking at mid-day.
	var span := set_h - rise
	if span <= 0.0:
		span = 12.0
	var t := (hour - rise) / span
	var above := t >= 0.0 and t <= 1.0
	var elev: float
	var azim: float
	if above:
		elev = sin(t * PI) * deg_to_rad(max_elev_deg)
		azim = lerpf(-PI * 0.5, PI * 0.5, t) # east -> west
	else:
		# Below horizon: keep moving under the world so the opposite body can rise.
		var night_t: float
		if hour >= set_h:
			night_t = (hour - set_h) / maxf(24.0 - span, 0.1)
		else:
			night_t = (hour + (24.0 - set_h)) / maxf(24.0 - span, 0.1)
		elev = -sin(clampf(night_t, 0.0, 1.0) * PI) * deg_to_rad(max_elev_deg * 0.85)
		azim = lerpf(PI * 0.5, PI * 1.5, clampf(night_t, 0.0, 1.0))
	var dir := Vector3(sin(azim) * cos(elev), sin(elev), -cos(azim) * cos(elev)).normalized()
	return dir


func _in_window(hour: float, start: float, end: float) -> bool:
	var h := fposmod(hour, 24.0)
	var s := fposmod(start, 24.0)
	var e := fposmod(end, 24.0)
	if s <= e:
		return h >= s and h <= e
	return h >= s or h <= e


func _window_t(hour: float, start: float, end: float) -> float:
	var h := fposmod(hour, 24.0)
	var s := fposmod(start, 24.0)
	var e := fposmod(end, 24.0)
	var span: float
	var offset: float
	if s <= e:
		span = maxf(e - s, 0.001)
		offset = h - s
	else:
		span = maxf((24.0 - s) + e, 0.001)
		offset = (h - s) if h >= s else ((24.0 - s) + h)
	return clampf(offset / span, 0.0, 1.0)


func _is_night_hour(hour: float, dusk_end: float, dawn_start: float) -> bool:
	return _in_window(hour, dusk_end, dawn_start)
