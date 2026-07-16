class_name PlayerCombat
extends Node
## Sword combat: swing, hitbox window, block, and dodge.

signal attack_started
signal attack_finished
signal hit_confirmed(target: Node, damage: int)
signal block_started
signal block_stopped
signal dodge_started
signal dodge_finished

@export var hitbox: HitboxComponent
@export var sword: SwordWeapon
@export var attack_damage: int = 10
@export var attack_active_duration: float = 0.22
@export var attack_cooldown: float = 0.4
@export var dodge_duration: float = 0.35
@export var dodge_speed: float = 12.0
@export var dodge_invuln_duration: float = 0.3

var is_attacking: bool = false
var is_blocking: bool = false
var is_dodging: bool = false

var _cooldown_left: float = 0.0
var _active_left: float = 0.0
var _dodge_left: float = 0.0
var _invuln_left: float = 0.0


func _ready() -> void:
	call_deferred("_connect_hitbox")


func _connect_hitbox() -> void:
	if hitbox != null and not hitbox.hit_landed.is_connected(_on_hit_landed):
		hitbox.hit_landed.connect(_on_hit_landed)


func _process(delta: float) -> void:
	if _cooldown_left > 0.0:
		_cooldown_left = maxf(0.0, _cooldown_left - delta)
	if _active_left > 0.0:
		_active_left = maxf(0.0, _active_left - delta)
		if _active_left <= 0.0 and hitbox != null:
			hitbox.disable()
	if _dodge_left > 0.0:
		_dodge_left = maxf(0.0, _dodge_left - delta)
		if _dodge_left <= 0.0 and is_dodging:
			is_dodging = false
			dodge_finished.emit()
	if _invuln_left > 0.0:
		_invuln_left = maxf(0.0, _invuln_left - delta)
	if is_attacking and _cooldown_left <= 0.0 and _active_left <= 0.0:
		is_attacking = false
		attack_finished.emit()


func try_attack() -> bool:
	if is_attacking or is_dodging or _cooldown_left > 0.0:
		return false
	is_attacking = true
	_cooldown_left = attack_cooldown
	_active_left = attack_active_duration
	if hitbox != null:
		hitbox.damage = attack_damage
		hitbox.enable()
	if sword != null:
		sword.play_swing()
	AudioManager.play_player_attack()
	attack_started.emit()
	return true


func set_blocking(blocking: bool) -> void:
	if is_dodging:
		return
	if blocking == is_blocking:
		return
	is_blocking = blocking
	if is_blocking:
		block_started.emit()
	else:
		block_stopped.emit()


func try_dodge() -> bool:
	if is_dodging or is_attacking:
		return false
	is_blocking = false
	is_dodging = true
	_dodge_left = dodge_duration
	_invuln_left = dodge_invuln_duration
	AudioManager.play_player_dodge()
	dodge_started.emit()
	return true


func is_invulnerable() -> bool:
	return _invuln_left > 0.0


func modify_incoming_damage(info: DamageInfo) -> void:
	if info == null:
		return
	if is_invulnerable():
		info.amount = 0
		return
	if is_blocking and info.amount > 0:
		info.is_blocked = true
		var reduction: float = 0.5
		var shield: EquipmentData = InventoryManager.get_equipped(EquipmentData.EquipmentSlot.SHIELD)
		if shield != null:
			reduction = clampf(shield.block_damage_reduction, 0.2, 0.9)
		info.amount = maxi(1, int(round(float(info.amount) * (1.0 - reduction))))


func _on_hit_landed(hurtbox: HurtboxComponent, info: DamageInfo) -> void:
	var target: Node = hurtbox.get_owner_node()
	hit_confirmed.emit(target, info.amount)
