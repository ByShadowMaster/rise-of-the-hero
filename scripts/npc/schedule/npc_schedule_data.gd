class_name NpcScheduleData
extends Resource
## Reusable time-of-day schedule. Slots are evaluated by hour (0–24).

enum Activity {
	WORK,
	WANDER,
	RETURN_HOME,
	SLEEP,
}

@export_group("Day Parts (hours)")
@export_range(0.0, 24.0, 0.25) var morning_start: float = 6.0
@export_range(0.0, 24.0, 0.25) var afternoon_start: float = 12.0
@export_range(0.0, 24.0, 0.25) var evening_start: float = 17.0
@export_range(0.0, 24.0, 0.25) var night_start: float = 20.0

@export_group("Activities")
@export var morning_activity: Activity = Activity.WORK
@export var afternoon_activity: Activity = Activity.WANDER
@export var evening_activity: Activity = Activity.RETURN_HOME
@export var night_activity: Activity = Activity.SLEEP

@export_group("Movement")
@export_range(0.5, 8.0, 0.1) var move_speed: float = 2.4
@export_range(0.2, 3.0, 0.05) var arrive_distance: float = 0.55
@export_range(1.0, 30.0, 0.5) var wander_radius: float = 7.0
@export_range(2.0, 60.0, 0.5) var wander_repath_seconds: float = 8.0

@export_group("Interaction")
@export var can_talk_while_working: bool = true
@export var can_talk_while_wandering: bool = true
@export var can_talk_while_returning: bool = true
@export var can_talk_while_sleeping: bool = false


func activity_at_hour(hour: float) -> Activity:
	var h := fposmod(hour, 24.0)
	var morning := fposmod(morning_start, 24.0)
	var afternoon := fposmod(afternoon_start, 24.0)
	var evening := fposmod(evening_start, 24.0)
	var night := fposmod(night_start, 24.0)
	# Night wraps past midnight until morning.
	if _in_range(h, night, morning):
		return night_activity
	if _in_range(h, morning, afternoon):
		return morning_activity
	if _in_range(h, afternoon, evening):
		return afternoon_activity
	return evening_activity


func day_part_name(hour: float) -> StringName:
	var activity := activity_at_hour(hour)
	match activity:
		Activity.WORK:
			return &"morning"
		Activity.WANDER:
			return &"afternoon"
		Activity.RETURN_HOME:
			return &"evening"
		_:
			return &"night"


func activity_name(activity: Activity) -> StringName:
	match activity:
		Activity.WORK:
			return &"work"
		Activity.WANDER:
			return &"wander"
		Activity.RETURN_HOME:
			return &"return_home"
		_:
			return &"sleep"


func can_talk_during(activity: Activity) -> bool:
	match activity:
		Activity.WORK:
			return can_talk_while_working
		Activity.WANDER:
			return can_talk_while_wandering
		Activity.RETURN_HOME:
			return can_talk_while_returning
		_:
			return can_talk_while_sleeping


static func _in_range(hour: float, start: float, end: float) -> bool:
	if start <= end:
		return hour >= start and hour < end
	return hour >= start or hour < end
