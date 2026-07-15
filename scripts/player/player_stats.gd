class_name PlayerStats
extends Node
## Runtime player combat and progression stats.
## `base_*` are character stats; public fields are effective (base + equipment).

signal stats_changed
signal leveled_up(new_level: int)
signal experience_changed(current: int, required: int, level: int)

@export var level_curve: LevelCurveData

var base_max_health: int = 100
var base_attack: int = 5
var base_defense: int = 0
var base_move_speed: float = 5.0

var max_health: int = 100
var attack: int = 5
var defense: int = 0
var move_speed: float = 5.0
var level: int = 1
var experience: int = 0


func setup_from_data(data: PlayerStatsData) -> void:
	if data == null:
		return
	base_max_health = data.max_health
	base_attack = data.attack
	base_defense = data.defense
	base_move_speed = data.move_speed
	level = data.level
	experience = data.experience
	recompute_effective_stats()
	_emit_experience()


func recompute_effective_stats(bonuses: Dictionary = {}) -> void:
	if bonuses.is_empty() and InventoryManager != null:
		bonuses = InventoryManager.get_equipment_bonuses()
	max_health = base_max_health + int(bonuses.get("max_health", 0))
	attack = base_attack + int(bonuses.get("attack", 0))
	defense = base_defense + int(bonuses.get("defense", 0))
	move_speed = base_move_speed + float(bonuses.get("move_speed", 0.0))
	stats_changed.emit()


func add_experience(amount: int) -> void:
	if amount <= 0:
		return
	experience += amount
	if level_curve != null:
		var safety: int = 0
		while experience >= level_curve.experience_to_reach(level + 1) and safety < 50:
			var previous_level: int = level
			_level_up()
			safety += 1
			if level == previous_level:
				break
	_emit_experience()


func _level_up() -> void:
	level += 1
	if level_curve != null:
		base_max_health += level_curve.health_per_level
		base_attack += level_curve.attack_per_level
		base_defense += level_curve.defense_per_level
	recompute_effective_stats()
	leveled_up.emit(level)
	EventBus.player_leveled_up.emit(level)


func _emit_experience() -> void:
	var required: int = 0
	if level_curve != null:
		required = level_curve.experience_to_reach(level + 1)
	experience_changed.emit(experience, required, level)
	EventBus.player_experience_changed.emit(experience, required, level)


func write_to_save_data(data: SaveData) -> void:
	data.max_health = base_max_health
	data.attack = base_attack
	data.defense = base_defense
	data.move_speed = base_move_speed
	data.level = level
	data.experience = experience


func apply_save_data(data: SaveData) -> void:
	base_max_health = data.max_health
	base_attack = data.attack
	base_defense = data.defense
	base_move_speed = data.move_speed
	level = data.level
	experience = data.experience
	recompute_effective_stats()
	_emit_experience()
