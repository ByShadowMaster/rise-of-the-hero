class_name BossAttackData
extends Resource
## Reusable definition for a boss special attack.

enum AttackType {
	MELEE,
	CHARGE,
}

@export var id: StringName = &""
@export var attack_type: AttackType = AttackType.MELEE
@export var weight: float = 1.0
@export var damage: int = 10
@export var knockback: float = 6.0
@export var cooldown: float = 1.5
@export var active_duration: float = 0.3
@export var windup_duration: float = 0.2
@export var range_min: float = 0.0
@export var range_max: float = 3.0
## Charge-only: rush speed toward the player.
@export var charge_speed: float = 14.0
@export var charge_duration: float = 0.75
