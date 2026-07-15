class_name PotionData
extends ItemData
## Consumable potion data.

enum PotionEffect {
	HEAL,
	BUFF_ATTACK,
	BUFF_DEFENSE,
}

@export var potion_effect: PotionEffect = PotionEffect.HEAL
@export var effect_value: int = 25
@export var effect_duration: float = 0.0
