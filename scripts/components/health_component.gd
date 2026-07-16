class_name HealthComponent
extends Node
## Reusable health container for player, enemies, and bosses.

signal health_changed(current: int, maximum: int)
signal died
signal damaged(info: DamageInfo)
signal healed(amount: int)

@export var max_health: int = 100
@export var current_health: int = 100
@export var defense: int = 0
@export var is_invulnerable: bool = false

var is_dead: bool = false


func _ready() -> void:
	current_health = clampi(current_health, 0, max_health)
	health_changed.emit(current_health, max_health)


func apply_damage(info: DamageInfo) -> int:
	if is_dead or is_invulnerable or info == null:
		return 0
	if info.amount <= 0:
		damaged.emit(info)
		return 0
	# Always deal at least 1 so defense cannot fully nullify hits.
	var mitigated: int = maxi(1, info.amount - defense)
	current_health = maxi(0, current_health - mitigated)
	damaged.emit(info)
	health_changed.emit(current_health, max_health)
	if current_health <= 0:
		is_dead = true
		died.emit()
	return mitigated


func heal(amount: int) -> int:
	if is_dead or amount <= 0:
		return 0
	var before: int = current_health
	current_health = mini(max_health, current_health + amount)
	var restored: int = current_health - before
	if restored > 0:
		healed.emit(restored)
		health_changed.emit(current_health, max_health)
	return restored


func set_max_health(value: int, refill: bool = false) -> void:
	max_health = maxi(1, value)
	if refill:
		current_health = max_health
	else:
		current_health = mini(current_health, max_health)
	health_changed.emit(current_health, max_health)


func reset_health() -> void:
	is_dead = false
	is_invulnerable = false
	current_health = max_health
	health_changed.emit(current_health, max_health)


func revive(amount: int = -1) -> void:
	is_dead = false
	is_invulnerable = false
	if amount < 0:
		current_health = max_health
	else:
		current_health = clampi(amount, 1, max_health)
	health_changed.emit(current_health, max_health)
