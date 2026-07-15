class_name CombatResolver
extends RefCounted
## Shared combat math helpers.

static func calculate_damage(base_attack: int, target_defense: int, block_multiplier: float = 1.0) -> int:
	var raw: int = maxi(1, base_attack - target_defense)
	return maxi(1, int(round(float(raw) * block_multiplier)))


static func roll_gold(min_value: int, max_value: int) -> int:
	if max_value < min_value:
		return min_value
	return randi_range(min_value, max_value)
