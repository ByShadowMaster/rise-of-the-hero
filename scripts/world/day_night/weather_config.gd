class_name WeatherConfig
extends Resource
## Tunables for dynamic weather selection and transitions.

@export_group("Transitions")
@export_range(1.0, 120.0, 0.5) var transition_seconds: float = 12.0
@export var auto_cycle: bool = true
@export_range(30.0, 900.0, 1.0) var min_duration_seconds: float = 90.0
@export_range(30.0, 1800.0, 1.0) var max_duration_seconds: float = 240.0

@export_group("Base Weights")
@export_range(0.0, 10.0, 0.1) var weight_clear: float = 4.0
@export_range(0.0, 10.0, 0.1) var weight_rain: float = 2.0
@export_range(0.0, 10.0, 0.1) var weight_storm: float = 0.8
@export_range(0.0, 10.0, 0.1) var weight_fog: float = 1.5

@export_group("Period Bias (added to base weights)")
@export var dawn_fog_bonus: float = 2.0
@export var dusk_fog_bonus: float = 1.5
@export var day_rain_bonus: float = 0.8
@export var night_storm_bonus: float = 0.6
@export var night_clear_bonus: float = 0.5

@export_group("Particles")
@export_range(0.0, 400.0, 1.0) var rain_amount: float = 220.0
@export_range(0.0, 400.0, 1.0) var storm_rain_amount: float = 340.0
@export_range(0.0, 80.0, 1.0) var fog_amount: float = 28.0
@export_range(4.0, 40.0, 0.5) var particle_follow_radius: float = 14.0

@export_group("Lightning")
@export_range(2.0, 40.0, 0.5) var storm_lightning_min_gap: float = 6.0
@export_range(2.0, 60.0, 0.5) var storm_lightning_max_gap: float = 18.0
@export_range(0.05, 1.0, 0.01) var lightning_flash_seconds: float = 0.18
