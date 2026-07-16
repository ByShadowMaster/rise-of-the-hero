class_name DayNightConfig
extends Resource
## Tunable day/night cycle parameters. Edit in the inspector or via .tres.

@export_group("Time")
## Real-time seconds for a full 24h cycle.
@export_range(60.0, 7200.0, 1.0) var day_length_seconds: float = 900.0
## Starting hour when the cycle begins (0–24).
@export_range(0.0, 24.0, 0.05) var start_hour: float = 8.0
@export var pause_when_game_paused: bool = true

@export_group("Celestial Schedule")
@export_range(0.0, 24.0, 0.05) var sunrise_hour: float = 6.0
@export_range(0.0, 24.0, 0.05) var sunset_hour: float = 18.5
## Hours around sunrise/sunset for warm transition blending.
@export_range(0.25, 3.0, 0.05) var dawn_duration_hours: float = 1.25
@export_range(0.25, 3.0, 0.05) var dusk_duration_hours: float = 1.25

@export_group("Sun")
@export var sun_day_color: Color = Color(1.0, 0.96, 0.88)
@export var sun_dawn_color: Color = Color(1.0, 0.62, 0.35)
@export var sun_dusk_color: Color = Color(1.0, 0.45, 0.22)
@export_range(0.0, 4.0, 0.01) var sun_day_energy: float = 1.15
@export_range(0.0, 4.0, 0.01) var sun_dawn_energy: float = 0.85
@export_range(0.0, 4.0, 0.01) var sun_dusk_energy: float = 0.75
@export_range(0.0, 1.0, 0.01) var sun_night_energy: float = 0.0
@export_range(0.0, 90.0, 0.5) var sun_max_elevation_deg: float = 62.0

@export_group("Moon")
@export var moon_color: Color = Color(0.55, 0.65, 0.95)
@export_range(0.0, 2.0, 0.01) var moon_night_energy: float = 0.28
@export_range(0.0, 1.0, 0.01) var moon_day_energy: float = 0.0
@export_range(0.0, 90.0, 0.5) var moon_max_elevation_deg: float = 48.0

@export_group("Ambient Light")
@export var ambient_day_color: Color = Color(0.62, 0.68, 0.74)
@export var ambient_dawn_color: Color = Color(0.78, 0.55, 0.42)
@export var ambient_dusk_color: Color = Color(0.72, 0.42, 0.38)
@export var ambient_night_color: Color = Color(0.18, 0.22, 0.38)
@export_range(0.0, 2.0, 0.01) var ambient_day_energy: float = 0.55
@export_range(0.0, 2.0, 0.01) var ambient_dawn_energy: float = 0.42
@export_range(0.0, 2.0, 0.01) var ambient_dusk_energy: float = 0.38
@export_range(0.0, 2.0, 0.01) var ambient_night_energy: float = 0.18

@export_group("Sky / Background")
@export var sky_day_color: Color = Color(0.55, 0.62, 0.72)
@export var sky_dawn_color: Color = Color(0.85, 0.55, 0.38)
@export var sky_dusk_color: Color = Color(0.72, 0.32, 0.28)
@export var sky_night_color: Color = Color(0.06, 0.08, 0.16)

@export_group("Kenney Skyboxes")
@export var use_skyboxes: bool = true
@export var skybox_day: Texture2D
@export var skybox_morning: Texture2D
@export var skybox_night: Texture2D
## Optional zone override (corrupted / demon castle).
@export var skybox_alien: Texture2D
@export var skybox_space: Texture2D
@export_range(0.2, 2.0, 0.01) var skybox_energy_day: float = 1.0
@export_range(0.2, 2.0, 0.01) var skybox_energy_dawn: float = 0.95
@export_range(0.2, 2.0, 0.01) var skybox_energy_dusk: float = 0.9
@export_range(0.2, 2.0, 0.01) var skybox_energy_night: float = 0.75
@export var skybox_tint_day: Color = Color(1, 1, 1)
@export var skybox_tint_dawn: Color = Color(1.05, 0.95, 0.88)
@export var skybox_tint_dusk: Color = Color(1.08, 0.85, 0.78)
@export var skybox_tint_night: Color = Color(0.85, 0.9, 1.05)

@export_group("Fog")
@export var fog_day_color: Color = Color(0.62, 0.68, 0.72)
@export var fog_dawn_color: Color = Color(0.82, 0.6, 0.45)
@export var fog_dusk_color: Color = Color(0.7, 0.4, 0.35)
@export var fog_night_color: Color = Color(0.12, 0.14, 0.22)
@export_range(0.0, 0.05, 0.0001) var fog_day_density: float = 0.0035
@export_range(0.0, 0.05, 0.0001) var fog_dawn_density: float = 0.0055
@export_range(0.0, 0.05, 0.0001) var fog_dusk_density: float = 0.006
@export_range(0.0, 0.05, 0.0001) var fog_night_density: float = 0.0085
@export_range(0.0, 1.0, 0.01) var fog_sky_affect_day: float = 0.55
@export_range(0.0, 1.0, 0.01) var fog_sky_affect_night: float = 0.85

@export_group("Night Lights")
## Multiplier applied to nodes in group "night_light" (lanterns, baskets, etc.).
@export_range(0.0, 4.0, 0.01) var night_light_energy_day: float = 0.15
@export_range(0.0, 4.0, 0.01) var night_light_energy_night: float = 1.35
