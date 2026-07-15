class_name WorldEventData
extends Resource
## Authoring data for a dynamic world event. Register via WorldEventCatalog / WorldEventManager.

enum EventType {
	TRAVELING_MERCHANT,
	BANDIT_AMBUSH,
	WOLF_PACK,
	LOST_TRAVELER,
	HIDDEN_TREASURE,
	ABANDONED_CAMP,
	RARE_ENEMY,
	RESOURCE_CARAVAN,
	VILLAGE_DEFENSE,
	CUSTOM,
}

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var event_type: EventType = EventType.CUSTOM
## Relative spawn weight when eligible.
@export var weight: float = 1.0
## Empty = any non-blocked region.
@export var allowed_regions: Array[StringName] = []
@export var blocked_regions: Array[StringName] = []
@export var min_distance_from_player: float = 28.0
@export var max_distance_from_player: float = 70.0
@export var lifetime_seconds: float = 180.0
@export var cooldown_seconds: float = 120.0
@export var discover_radius: float = 18.0
@export var reward_gold: int = 0
@export var reward_experience: int = 0
@export var reward_item_ids: Array[StringName] = []
@export var reward_item_quantities: Array[int] = []
@export var enemy_count: int = 0
@export var enemy_id: StringName = &"wolf"
@export var beacon_color: Color = Color(0.85, 0.75, 0.35, 0.85)


static func type_label(value: EventType) -> String:
	match value:
		EventType.TRAVELING_MERCHANT:
			return "Traveling Merchant"
		EventType.BANDIT_AMBUSH:
			return "Bandit Ambush"
		EventType.WOLF_PACK:
			return "Wolf Pack"
		EventType.LOST_TRAVELER:
			return "Lost Traveler"
		EventType.HIDDEN_TREASURE:
			return "Hidden Treasure"
		EventType.ABANDONED_CAMP:
			return "Abandoned Camp"
		EventType.RARE_ENEMY:
			return "Rare Enemy"
		EventType.RESOURCE_CARAVAN:
			return "Resource Caravan"
		EventType.VILLAGE_DEFENSE:
			return "Village Defense"
		_:
			return "World Event"
