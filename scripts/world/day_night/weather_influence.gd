class_name WeatherInfluence
extends Resource
## Additive/multiplicative modifiers layered on top of day/night lighting.
## WeatherSystem lerps between influences and pushes the result into DayNightCycle.

@export_group("Light")
@export_range(0.0, 2.0, 0.01) var sun_energy_mult: float = 1.0
@export_range(0.0, 2.0, 0.01) var moon_energy_mult: float = 1.0
@export_range(0.0, 2.0, 0.01) var ambient_energy_mult: float = 1.0
@export var sun_color_tint: Color = Color(1, 1, 1, 1)
@export var moon_color_tint: Color = Color(1, 1, 1, 1)
@export var ambient_color_tint: Color = Color(1, 1, 1, 1)

@export_group("Atmosphere")
@export var sky_color_tint: Color = Color(1, 1, 1, 1)
@export var fog_color_tint: Color = Color(1, 1, 1, 1)
@export_range(0.0, 3.0, 0.01) var fog_density_mult: float = 1.0
@export_range(-0.02, 0.05, 0.0001) var fog_density_add: float = 0.0

@export_group("FX Weights")
## 0–1 particle / audio drivers (consumed by WeatherSystem, not DayNightCycle).
@export_range(0.0, 1.0, 0.01) var rain_intensity: float = 0.0
@export_range(0.0, 1.0, 0.01) var fog_intensity: float = 0.0
@export_range(0.0, 1.0, 0.01) var storm_intensity: float = 0.0
@export_range(0.0, 1.0, 0.01) var wind_intensity: float = 0.0

@export_group("Time")
## Scales how fast the day advances (1 = normal).
@export_range(0.0, 4.0, 0.01) var time_scale_mult: float = 1.0


static func clear() -> Resource:
	return new()


func duplicate_influence() -> Resource:
	return duplicate(true)


static func lerp_influence(a: Resource, b: Resource, t: float) -> Resource:
	var out: Resource = new()
	var aa: Resource = a if a != null else clear()
	var bb: Resource = b if b != null else clear()
	var k := clampf(t, 0.0, 1.0)
	out.sun_energy_mult = lerpf(float(aa.sun_energy_mult), float(bb.sun_energy_mult), k)
	out.moon_energy_mult = lerpf(float(aa.moon_energy_mult), float(bb.moon_energy_mult), k)
	out.ambient_energy_mult = lerpf(float(aa.ambient_energy_mult), float(bb.ambient_energy_mult), k)
	out.sun_color_tint = (aa.sun_color_tint as Color).lerp(bb.sun_color_tint, k)
	out.moon_color_tint = (aa.moon_color_tint as Color).lerp(bb.moon_color_tint, k)
	out.ambient_color_tint = (aa.ambient_color_tint as Color).lerp(bb.ambient_color_tint, k)
	out.sky_color_tint = (aa.sky_color_tint as Color).lerp(bb.sky_color_tint, k)
	out.fog_color_tint = (aa.fog_color_tint as Color).lerp(bb.fog_color_tint, k)
	out.fog_density_mult = lerpf(float(aa.fog_density_mult), float(bb.fog_density_mult), k)
	out.fog_density_add = lerpf(float(aa.fog_density_add), float(bb.fog_density_add), k)
	out.rain_intensity = lerpf(float(aa.rain_intensity), float(bb.rain_intensity), k)
	out.fog_intensity = lerpf(float(aa.fog_intensity), float(bb.fog_intensity), k)
	out.storm_intensity = lerpf(float(aa.storm_intensity), float(bb.storm_intensity), k)
	out.wind_intensity = lerpf(float(aa.wind_intensity), float(bb.wind_intensity), k)
	out.time_scale_mult = lerpf(float(aa.time_scale_mult), float(bb.time_scale_mult), k)
	return out
