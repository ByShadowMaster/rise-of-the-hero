class_name WorldEventCatalog
extends RefCounted
## Registers default dynamic world events. Add entries here to expand later.


static func register_all() -> void:
	_reg(
		&"evt_traveling_merchant",
		"Traveling Merchant",
		"A peddler rests ahead with rare goods.",
		WorldEventData.EventType.TRAVELING_MERCHANT,
		1.1,
		[&"forest", &"ruins", &"cave", &"swamp"],
		[],
		45.0, 160.0, 40, 40, [&"health_potion", &"iron_ore"], [1, 2],
		0, &"", Color(0.55, 0.75, 0.95)
	)
	_reg(
		&"evt_bandit_ambush",
		"Bandit Ambush",
		"Hostile figures watch the trail...",
		WorldEventData.EventType.BANDIT_AMBUSH,
		1.2,
		[&"forest", &"ruins", &"corrupted", &"swamp"],
		[&"village"],
		50.0, 140.0, 55, 80, [&"wolf_fang", &"wolf_pelt"], [1, 1],
		3, &"wolf", Color(0.9, 0.35, 0.3)
	)
	_reg(
		&"evt_wolf_pack",
		"Wolf Pack Attack",
		"Howls rise nearby — a pack on the hunt.",
		WorldEventData.EventType.WOLF_PACK,
		1.4,
		[&"forest", &"swamp", &"ruins"],
		[&"village", &"demon_castle"],
		40.0, 110.0, 45, 55, [&"wolf_pelt"], [2],
		4, &"wolf", Color(0.75, 0.55, 0.4)
	)
	_reg(
		&"evt_lost_traveler",
		"Lost Traveler",
		"Someone waves faintly from the path.",
		WorldEventData.EventType.LOST_TRAVELER,
		1.0,
		[&"forest", &"cave", &"ruins", &"swamp"],
		[],
		50.0, 150.0, 35, 50, [&"wood", &"health_potion"], [3, 1],
		0, &"", Color(0.7, 0.85, 0.55)
	)
	_reg(
		&"evt_hidden_treasure",
		"Hidden Treasure",
		"Something glints in the brush...",
		WorldEventData.EventType.HIDDEN_TREASURE,
		0.9,
		[&"forest", &"cave", &"ruins", &"corrupted", &"swamp"],
		[&"village"],
		55.0, 170.0, 60, 90, [&"iron_ore", &"stone"], [2, 2],
		0, &"", Color(0.95, 0.8, 0.25)
	)
	_reg(
		&"evt_abandoned_camp",
		"Abandoned Camp",
		"A cold campfire and scattered packs lie ahead.",
		WorldEventData.EventType.ABANDONED_CAMP,
		1.0,
		[&"forest", &"ruins", &"swamp", &"corrupted"],
		[],
		48.0, 140.0, 40, 70, [&"wood", &"slime_gel"], [4, 2],
		1, &"slime", Color(0.65, 0.55, 0.4)
	)
	_reg(
		&"evt_rare_enemy",
		"Rare Enemy Spawn",
		"A powerful beast stalks this ground.",
		WorldEventData.EventType.RARE_ENEMY,
		0.7,
		[&"forest", &"cave", &"ruins", &"corrupted", &"swamp"],
		[&"village"],
		60.0, 180.0, 80, 140, [&"ancient_bone", &"spider_venom"], [1, 1],
		1, &"wolf", Color(0.75, 0.35, 0.85)
	)
	_reg(
		&"evt_resource_caravan",
		"Resource Caravan",
		"A wrecked caravan spills supplies across the road.",
		WorldEventData.EventType.RESOURCE_CARAVAN,
		1.1,
		[&"forest", &"ruins", &"cave"],
		[],
		45.0, 130.0, 50, 65, [&"wood", &"stone", &"iron_ore"], [3, 3, 2],
		2, &"slime", Color(0.55, 0.7, 0.45)
	)
	_reg(
		&"evt_village_defense",
		"Village Defense",
		"Cries rise from the village — beasts breach the fence!",
		WorldEventData.EventType.VILLAGE_DEFENSE,
		0.85,
		[&"village", &"forest"],
		[],
		35.0, 90.0, 70, 120, [&"health_potion", &"wolf_pelt"], [2, 2],
		5, &"wolf", Color(0.95, 0.45, 0.35)
	)


static func _reg(
	id: StringName,
	display_name: String,
	description: String,
	etype: WorldEventData.EventType,
	weight: float,
	allowed: Array,
	blocked: Array,
	lifetime: float,
	cooldown: float,
	gold: int,
	xp: int,
	item_ids: Array,
	item_qtys: Array,
	enemy_count: int,
	enemy_id: StringName,
	beacon: Color
) -> void:
	var data := WorldEventData.new()
	data.id = id
	data.display_name = display_name
	data.description = description
	data.event_type = etype
	data.weight = weight
	var allow: Array[StringName] = []
	for entry in allowed:
		allow.append(entry as StringName)
	data.allowed_regions = allow
	var block: Array[StringName] = []
	for entry in blocked:
		block.append(entry as StringName)
	data.blocked_regions = block
	data.lifetime_seconds = lifetime
	data.cooldown_seconds = cooldown
	data.reward_gold = gold
	data.reward_experience = xp
	var ids: Array[StringName] = []
	for entry in item_ids:
		ids.append(entry as StringName)
	data.reward_item_ids = ids
	var qtys: Array[int] = []
	for entry in item_qtys:
		qtys.append(int(entry))
	data.reward_item_quantities = qtys
	data.enemy_count = enemy_count
	data.enemy_id = enemy_id
	data.beacon_color = beacon
	if etype == WorldEventData.EventType.VILLAGE_DEFENSE:
		data.min_distance_from_player = 12.0
		data.max_distance_from_player = 36.0
	elif etype == WorldEventData.EventType.TRAVELING_MERCHANT or etype == WorldEventData.EventType.LOST_TRAVELER:
		data.min_distance_from_player = 22.0
		data.max_distance_from_player = 55.0
	WorldEventManager.register_event(data)
