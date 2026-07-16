extends Node
## Global signal hub for decoupled gameplay systems.

signal player_spawned(player: Node)
signal player_died
signal player_respawned(player: Node, gold_lost: int)
signal player_health_changed(current: int, maximum: int)
signal player_experience_changed(current: int, required: int, level: int)
signal player_gold_changed(amount: int)
signal player_leveled_up(new_level: int)

signal damage_dealt(target: Node, info: DamageInfo)
signal enemy_died(enemy: Node, enemy_id: StringName)
signal boss_encounter_started(boss_id: StringName)
signal boss_health_changed(current: int, maximum: int, title: String)
signal boss_phase_changed(boss_id: StringName, phase: int)
signal boss_defeated(boss_id: StringName)

signal item_picked_up(item: ItemData, quantity: int)
signal notice(message: String)
signal inventory_opened
signal inventory_closed

signal quest_accepted(quest_id: StringName)
signal quest_updated(quest_id: StringName)
signal quest_completed(quest_id: StringName)

signal interaction_available(prompt: String)
signal interaction_cleared
signal chest_opened(chest_id: StringName, items: Array, gold: int)
signal area_entered(area_id: StringName)
signal area_unlocked(area_id: StringName)

signal time_of_day_changed(hour: float, period: StringName)
signal day_night_period_changed(period: StringName, hour: float)
signal day_night_sunrise
signal day_night_sunset
signal weather_changed(influence: Resource)
signal weather_type_changed(weather_type: StringName)
signal npc_schedule_changed(npc_id: StringName, activity: StringName)

signal dialogue_started(npc: Node, dialogue: DialogueData)
signal dialogue_finished(npc: Node)
signal shop_requested(shop_data: ShopData)
signal blacksmith_requested(service: BlacksmithService)
signal blacksmith_upgrade_requested
signal crafting_requested(station: int)

signal world_event_started(event_id: StringName, site_uid: StringName)
signal world_event_discovered(event_id: StringName, site_uid: StringName)
signal world_event_completed(event_id: StringName, site_uid: StringName)
signal world_event_expired(event_id: StringName, site_uid: StringName)
signal story_ending_requested

signal game_paused
signal game_resumed
signal save_requested
signal load_requested
signal save_completed(success: bool)
signal load_completed(success: bool)
