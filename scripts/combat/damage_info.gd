class_name DamageInfo
extends RefCounted
## Immutable damage packet passed through combat systems.

var amount: int = 0
var source: Node = null
var knockback: Vector3 = Vector3.ZERO
var is_blocked: bool = false
var is_critical: bool = false
var hit_position: Vector3 = Vector3.ZERO


static func create(p_amount: int, p_source: Node = null) -> DamageInfo:
	var info := DamageInfo.new()
	info.amount = p_amount
	info.source = p_source
	return info
