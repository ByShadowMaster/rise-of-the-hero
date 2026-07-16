class_name LevelCurveData
extends Resource
## Experience thresholds per level.

@export var experience_per_level: PackedInt32Array = PackedInt32Array([100, 200, 350, 500, 750, 1000])
@export var health_per_level: int = 10
@export var attack_per_level: int = 2
@export var defense_per_level: int = 1


func experience_to_reach(level: int) -> int:
	if level <= 1:
		return 0
	var index: int = level - 2
	if index >= experience_per_level.size():
		return experience_per_level[experience_per_level.size() - 1] + (index - experience_per_level.size() + 1) * 1800
	return experience_per_level[index]
