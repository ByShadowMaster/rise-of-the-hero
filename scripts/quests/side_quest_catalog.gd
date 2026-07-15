class_name SideQuestCatalog
extends RefCounted
## Registers all authored side quests. Add entries here to expand later.


static func register_all() -> void:
	_register_village()
	_register_forest()
	_register_dungeon()
	_register_endgame()


static func _register_village() -> void:
	_q(
		&"side_v_slime_patrol",
		"Slime Patrol",
		"Slimes are creeping near the south fence. Thin their numbers.",
		QuestData.QuestRegion.VILLAGE,
		&"guard_captain",
		[_kill(&"obj_kill", "Defeat Slimes", &"slime", 3)],
		40, 60,
		[], [&"slime_gel"], [2]
	)
	_q(
		&"side_v_wood_run",
		"Wood for the Square",
		"The carpenter needs lumber. Gather wood from the wilds.",
		QuestData.QuestRegion.VILLAGE,
		&"farmer",
		[_collect(&"obj_wood", "Collect Wood", &"wood", 6)],
		35, 50,
		[], [&"wood"], [3]
	)
	_q(
		&"side_v_stone_load",
		"Stone Load",
		"Bring stone for village repairs.",
		QuestData.QuestRegion.VILLAGE,
		&"farmer",
		[_collect(&"obj_stone", "Collect Stone", &"stone", 5)],
		35, 50,
		[], [&"stone"], [2]
	)
	_q(
		&"side_v_lost_rake",
		"The Missing Rake",
		"A farmer's rake was left north of the village. Find it.",
		QuestData.QuestRegion.VILLAGE,
		&"farmer",
		[_find(&"obj_rake", "Find the Farmer's Rake", &"farmers_rake", 1)],
		50, 70,
		[], [&"wood", &"stone"], [2, 2]
	)
	_q(
		&"side_v_healer_supplies",
		"Healer's Supplies",
		"Gather slime gel, then deliver it to the Healer.",
		QuestData.QuestRegion.VILLAGE,
		&"healer",
		[
			_collect(&"obj_gel", "Collect Slime Gel", &"slime_gel", 3),
			_deliver(&"obj_del", "Deliver gel to the Healer", &"healer", &"slime_gel", 3),
		],
		70, 90,
		[], [&"health_potion"], [2]
	)
	_q(
		&"side_v_ore_to_forge",
		"Ore to the Forge",
		"Bring iron ore to the Blacksmith.",
		QuestData.QuestRegion.VILLAGE,
		&"blacksmith",
		[
			_collect(&"obj_ore", "Collect Iron Ore", &"iron_ore", 3),
			_deliver(&"obj_del", "Deliver ore to the Blacksmith", &"blacksmith", &"iron_ore", 3),
		],
		80, 100,
		[], [&"iron_ore"], [1],
		1, ItemData.ItemRarity.COMMON
	)
	_q(
		&"side_v_wolf_hides",
		"Winter Hides",
		"Hunters want wolf pelts for the cold season.",
		QuestData.QuestRegion.VILLAGE,
		&"guard_captain",
		[_collect(&"obj_pelt", "Collect Wolf Pelts", &"wolf_pelt", 3)],
		60, 85,
		[], [&"wolf_fang"], [1]
	)
	_q(
		&"side_v_lost_locket",
		"Silver Locket",
		"An heirloom locket was lost near the village shrine. Retrieve it.",
		QuestData.QuestRegion.VILLAGE,
		&"merchant",
		[_find(&"obj_locket", "Find the Lost Locket", &"lost_locket", 1)],
		55, 75,
		[], [&"health_potion"], [1],
		1, ItemData.ItemRarity.COMMON, EquipmentData.EquipmentSlot.GLOVES
	)
	_q(
		&"side_v_wolf_threat",
		"Wolves at the Gate",
		"Wolves grow bold. Thin the pack.",
		QuestData.QuestRegion.VILLAGE,
		&"guard_captain",
		[_kill(&"obj_wolves", "Defeat Wolves", &"wolf", 4)],
		70, 100,
		[], [&"wolf_pelt"], [2]
	)
	_q(
		&"side_v_ledger",
		"Merchant's Ledger",
		"Find the merchant's misplaced ledger near the road, then return it.",
		QuestData.QuestRegion.VILLAGE,
		&"merchant",
		[
			_find(&"obj_ledger", "Find the Merchant's Ledger", &"merchants_ledger", 1),
			_deliver(&"obj_del", "Return the ledger", &"merchant", &"merchants_ledger", 1),
		],
		65, 80,
		[], [&"wood"], [4]
	)


static func _register_forest() -> void:
	var need_main: Array[StringName] = [&"main_ch1_seal_of_the_forest"]
	_q(
		&"side_f_beast_cull",
		"Forest Beast Cull",
		"Clear slimes and wolves along the northern road.",
		QuestData.QuestRegion.FOREST,
		&"hunter",
		[_kill(&"obj_beasts", "Defeat forest beasts", &"", 8)],
		90, 140,
		[], [&"wolf_fang", &"slime_gel"], [2, 2],
		0, ItemData.ItemRarity.COMMON, EquipmentData.EquipmentSlot.WEAPON,
		[]
	)
	_q(
		&"side_f_essence",
		"Forest Essence",
		"Harvest Forest Essence from the wilds.",
		QuestData.QuestRegion.FOREST,
		&"alchemist",
		[_collect(&"obj_ess", "Collect Forest Essence", &"forest_essence", 1)],
		100, 150,
		[], [&"spider_venom"], [1]
	)
	_q(
		&"side_f_scout_forest",
		"Scout the Great Forest",
		"Enter the Great Forest and report what you find.",
		QuestData.QuestRegion.FOREST,
		&"hunter",
		[_explore(&"obj_exp", "Explore the Great Forest", &"forest", 1)],
		40, 70,
		[], [&"wood"], [5]
	)
	_q(
		&"side_f_hunters_map",
		"Hunter's Map",
		"Recover a lost hunting map deep in the woods.",
		QuestData.QuestRegion.FOREST,
		&"hunter",
		[_find(&"obj_map", "Find the Hunter's Map", &"hunters_map", 1)],
		85, 120,
		[], [&"wolf_pelt"], [2],
		1, ItemData.ItemRarity.RARE, EquipmentData.EquipmentSlot.BOOTS
	)
	_q(
		&"side_f_venom",
		"Venom Samples",
		"Collect spider venom for the Alchemist.",
		QuestData.QuestRegion.FOREST,
		&"alchemist",
		[_collect(&"obj_venom", "Collect Spider Venom", &"spider_venom", 3)],
		95, 130,
		[], [&"greater_health_potion"], [1]
	)
	_q(
		&"side_f_essence_delivery",
		"Essence Delivery",
		"Bring Forest Essence to the Alchemist.",
		QuestData.QuestRegion.FOREST,
		&"alchemist",
		[
			_collect(&"obj_ess", "Collect Forest Essence", &"forest_essence", 1),
			_deliver(&"obj_del", "Deliver essence to the Alchemist", &"alchemist", &"forest_essence", 1),
		],
		110, 160,
		[], [&"health_potion", &"spider_venom"], [2, 1]
	)
	_q(
		&"side_f_guardian_echo",
		"Guardian's Challenge",
		"Prove yourself against the Forest Guardian.",
		QuestData.QuestRegion.FOREST,
		&"hunter",
		[_kill(&"obj_boss", "Defeat the Forest Guardian", &"forest_guardian", 1)],
		200, 300,
		[], [&"forest_essence", &"guardian_heart"], [1, 1],
		1, ItemData.ItemRarity.RARE, EquipmentData.EquipmentSlot.WEAPON,
		need_main
	)
	_q(
		&"side_f_timber_and_ore",
		"Timber and Ore",
		"Stockpile wood and iron ore from the green.",
		QuestData.QuestRegion.FOREST,
		&"blacksmith",
		[
			_collect(&"obj_wood", "Collect Wood", &"wood", 8),
			_collect(&"obj_ore", "Collect Iron Ore", &"iron_ore", 4),
		],
		100, 140,
		[], [&"iron_ore", &"wood"], [2, 4]
	)
	_q(
		&"side_f_cave_edge",
		"Cave Mouth Scout",
		"Find the Cave Region east of the forest.",
		QuestData.QuestRegion.FOREST,
		&"hunter",
		[_explore(&"obj_cave", "Explore the Cave Region", &"cave", 1)],
		80, 110,
		[], [&"stone", &"iron_ore"], [3, 2]
	)
	_q(
		&"side_f_stolen_relic",
		"Stolen Relic",
		"Bandits dropped a relic in the forest. Find it.",
		QuestData.QuestRegion.FOREST,
		&"merchant",
		[_find(&"obj_relic", "Find the Stolen Relic", &"stolen_relic", 1)],
		120, 170,
		[], [&"iron_ore"], [2],
		1, ItemData.ItemRarity.RARE, EquipmentData.EquipmentSlot.SHIELD
	)


static func _register_dungeon() -> void:
	_q(
		&"side_d_enter_cave",
		"Into the Depths",
		"Descend into the Cave Region.",
		QuestData.QuestRegion.DUNGEON,
		&"scholar",
		[_explore(&"obj_cave", "Explore the Cave Region", &"cave", 1)],
		70, 100,
		[], [&"iron_ore"], [3]
	)
	_q(
		&"side_d_ore_veins",
		"Rich Veins",
		"Mine iron ore from the cave routes.",
		QuestData.QuestRegion.DUNGEON,
		&"scholar",
		[_collect(&"obj_ore", "Collect Iron Ore", &"iron_ore", 6)],
		110, 160,
		[], [&"iron_ore", &"stone"], [3, 3]
	)
	_q(
		&"side_d_clear_approach",
		"Clear the Approach",
		"Slay beasts surrounding the cave paths.",
		QuestData.QuestRegion.DUNGEON,
		&"guard_captain",
		[_kill(&"obj_kill", "Defeat forest beasts", &"", 10)],
		120, 180,
		[], [&"wolf_fang"], [3],
		1, ItemData.ItemRarity.RARE, EquipmentData.EquipmentSlot.HELMET
	)
	_q(
		&"side_d_scholars_tome",
		"Scholar's Tome",
		"Recover a lost tome from the dungeon tunnels.",
		QuestData.QuestRegion.DUNGEON,
		&"scholar",
		[_find(&"obj_tome", "Find the Scholar's Tome", &"scholars_tome", 1)],
		130, 190,
		[], [&"ancient_bone"], [1],
		1, ItemData.ItemRarity.RARE, EquipmentData.EquipmentSlot.CHEST
	)
	_q(
		&"side_d_ancient_bone",
		"Bone Harvest",
		"Collect ancient bones from ruined places.",
		QuestData.QuestRegion.DUNGEON,
		&"alchemist",
		[_collect(&"obj_bone", "Collect Ancient Bone", &"ancient_bone", 3)],
		140, 200,
		[], [&"spider_venom", &"ancient_bone"], [2, 1]
	)
	_q(
		&"side_d_ore_delivery",
		"Ore Shipment",
		"Deliver a heavy ore shipment to the Blacksmith.",
		QuestData.QuestRegion.DUNGEON,
		&"blacksmith",
		[
			_collect(&"obj_ore", "Collect Iron Ore", &"iron_ore", 5),
			_deliver(&"obj_del", "Deliver ore to the Blacksmith", &"blacksmith", &"iron_ore", 5),
		],
		150, 210,
		[], [&"steel_sword"], [1]
	)
	_q(
		&"side_d_stone_cache",
		"Stone Cache",
		"Stockpile stone from the rocky depths.",
		QuestData.QuestRegion.DUNGEON,
		&"farmer",
		[_collect(&"obj_stone", "Collect Stone", &"stone", 8)],
		90, 130,
		[], [&"stone"], [4]
	)
	_q(
		&"side_d_ruins_scout",
		"Ruined Kingdom Scout",
		"Reach the Ruined Kingdom beyond the forest.",
		QuestData.QuestRegion.DUNGEON,
		&"scholar",
		[_explore(&"obj_ruins", "Explore the Ruined Kingdom", &"ruins", 1)],
		120, 180,
		[], [&"ancient_bone"], [2]
	)
	_q(
		&"side_d_royal_signet",
		"Royal Signet",
		"Find a royal signet lost in the deep.",
		QuestData.QuestRegion.DUNGEON,
		&"scholar",
		[_find(&"obj_signet", "Find the Royal Signet", &"royal_signet", 1)],
		160, 230,
		[], [&"iron_ore"], [4],
		1, ItemData.ItemRarity.EPIC, EquipmentData.EquipmentSlot.GLOVES
	)
	_q(
		&"side_d_endurance",
		"Endurance Trial",
		"Survive a long hunt against beasts of the approaches.",
		QuestData.QuestRegion.DUNGEON,
		&"guard_captain",
		[_kill(&"obj_kill", "Defeat forest beasts", &"", 15)],
		180, 260,
		[], [&"wolf_pelt", &"slime_gel"], [3, 4],
		1, ItemData.ItemRarity.RARE, EquipmentData.EquipmentSlot.BOOTS
	)


static func _register_endgame() -> void:
	var need_main: Array[StringName] = [&"main_ch1_seal_of_the_forest"]
	_q(
		&"side_e_corrupted",
		"Edge of Corruption",
		"Enter the Corrupted Lands.",
		QuestData.QuestRegion.ENDGAME,
		&"seer",
		[_explore(&"obj_cor", "Explore the Corrupted Lands", &"corrupted", 1)],
		150, 220,
		[], [&"demon_crystal"], [1],
		0, ItemData.ItemRarity.COMMON, EquipmentData.EquipmentSlot.WEAPON,
		need_main
	)
	_q(
		&"side_e_demon_castle",
		"Shadow of the Castle",
		"Stand before the Demon Castle gates.",
		QuestData.QuestRegion.ENDGAME,
		&"seer",
		[_explore(&"obj_castle", "Explore the Demon Castle", &"demon_castle", 1)],
		180, 260,
		[], [&"demon_crystal"], [1],
		1, ItemData.ItemRarity.EPIC, EquipmentData.EquipmentSlot.SHIELD,
		need_main
	)
	_q(
		&"side_e_demon_crystal",
		"Crystallized Evil",
		"Gather Demon Crystals from the dark frontier.",
		QuestData.QuestRegion.ENDGAME,
		&"seer",
		[_collect(&"obj_crystal", "Collect Demon Crystal", &"demon_crystal", 2)],
		200, 300,
		[], [&"demon_crystal", &"ancient_bone"], [1, 2],
		0, ItemData.ItemRarity.COMMON, EquipmentData.EquipmentSlot.WEAPON,
		need_main
	)
	_q(
		&"side_e_corrupted_amulet",
		"Corrupted Amulet",
		"Recover a dangerous amulet from the blight.",
		QuestData.QuestRegion.ENDGAME,
		&"seer",
		[_find(&"obj_amulet", "Find the Corrupted Amulet", &"corrupted_amulet", 1)],
		220, 320,
		[], [&"spider_venom"], [2],
		1, ItemData.ItemRarity.EPIC, EquipmentData.EquipmentSlot.HELMET,
		need_main
	)
	_q(
		&"side_e_crystal_to_elder",
		"Crystal for the Elder",
		"Deliver Demon Crystal to the Village Elder.",
		QuestData.QuestRegion.ENDGAME,
		&"village_elder",
		[
			_collect(&"obj_crystal", "Collect Demon Crystal", &"demon_crystal", 1),
			_deliver(&"obj_del", "Deliver crystal to the Elder", &"village_elder", &"demon_crystal", 1),
		],
		240, 340,
		[], [&"greater_health_potion"], [2],
		1, ItemData.ItemRarity.EPIC, EquipmentData.EquipmentSlot.CHEST,
		need_main
	)
	_q(
		&"side_e_purge",
		"Purge the Approaches",
		"Cull beasts while the darkness watches.",
		QuestData.QuestRegion.ENDGAME,
		&"guard_captain",
		[_kill(&"obj_kill", "Defeat forest beasts", &"", 20)],
		220, 340,
		[], [&"wolf_fang", &"slime_gel"], [4, 4],
		1, ItemData.ItemRarity.EPIC, EquipmentData.EquipmentSlot.WEAPON,
		need_main
	)
	_q(
		&"side_e_bone_and_crystal",
		"Bones and Crystals",
		"Assemble rare materials from the outer lands.",
		QuestData.QuestRegion.ENDGAME,
		&"alchemist",
		[
			_collect(&"obj_bone", "Collect Ancient Bone", &"ancient_bone", 4),
			_collect(&"obj_crystal", "Collect Demon Crystal", &"demon_crystal", 2),
		],
		250, 360,
		[], [&"ancient_bone", &"demon_crystal"], [2, 1],
		0, ItemData.ItemRarity.COMMON, EquipmentData.EquipmentSlot.WEAPON,
		need_main
	)
	_q(
		&"side_e_swamp",
		"Through the Swamp",
		"Chart a path through the Swamp.",
		QuestData.QuestRegion.ENDGAME,
		&"hunter",
		[_explore(&"obj_swamp", "Explore the Swamp", &"swamp", 1)],
		160, 240,
		[], [&"spider_venom", &"wood"], [2, 4],
		0, ItemData.ItemRarity.COMMON, EquipmentData.EquipmentSlot.WEAPON,
		need_main
	)
	_q(
		&"side_e_key_fragment",
		"Key of Ages",
		"Find an Ancient Key Fragment rumored near the castle roads.",
		QuestData.QuestRegion.ENDGAME,
		&"scholar",
		[_find(&"obj_key", "Find Ancient Key Fragment", &"ancient_key_fragment", 1)],
		200, 300,
		[], [&"greater_health_potion"], [1],
		1, ItemData.ItemRarity.LEGENDARY, EquipmentData.EquipmentSlot.WEAPON,
		need_main
	)
	_q(
		&"side_e_signet_return",
		"Signet Returned",
		"Deliver the Royal Signet to the Village Elder.",
		QuestData.QuestRegion.ENDGAME,
		&"village_elder",
		[
			_find(&"obj_signet", "Find the Royal Signet", &"royal_signet", 1),
			_deliver(&"obj_del", "Deliver the signet to the Elder", &"village_elder", &"royal_signet", 1),
		],
		280, 400,
		[], [&"demon_crystal", &"knight_sword"], [1, 1],
		1, ItemData.ItemRarity.LEGENDARY, EquipmentData.EquipmentSlot.SHIELD,
		[&"side_d_royal_signet"]
	)


static func _q(
	id: StringName,
	display_name: String,
	description: String,
	region: QuestData.QuestRegion,
	giver: StringName,
	objectives: Array,
	gold: int,
	xp: int,
	reward_items: Array = [],
	reward_ids: Array = [],
	reward_qtys: Array = [],
	equip_count: int = 0,
	equip_rarity: ItemData.ItemRarity = ItemData.ItemRarity.COMMON,
	equip_slot: EquipmentData.EquipmentSlot = EquipmentData.EquipmentSlot.WEAPON,
	required: Array = []
) -> void:
	var quest := QuestData.new()
	quest.id = id
	quest.display_name = display_name
	quest.description = description
	quest.quest_type = QuestData.QuestType.SIDE
	quest.region = region
	quest.quest_giver_id = giver
	quest.reward_gold = gold
	quest.reward_experience = xp
	quest.reward_equipment_count = equip_count
	quest.reward_equipment_rarity = equip_rarity
	quest.reward_equipment_slot = equip_slot
	var objs: Array[QuestObjectiveData] = []
	for objective in objectives:
		if objective is QuestObjectiveData:
			objs.append(objective as QuestObjectiveData)
	quest.objectives = objs
	var items: Array[ItemData] = []
	for entry in reward_items:
		if entry is ItemData:
			items.append(entry as ItemData)
	quest.reward_items = items
	var ids: Array[StringName] = []
	for entry in reward_ids:
		ids.append(entry as StringName)
	quest.reward_item_ids = ids
	var qtys: Array[int] = []
	for entry in reward_qtys:
		qtys.append(int(entry))
	quest.reward_item_quantities = qtys
	var reqs: Array[StringName] = []
	for entry in required:
		reqs.append(entry as StringName)
	quest.required_quests = reqs
	QuestManager.register_quest(quest)


static func _kill(id: StringName, desc: String, target: StringName, amount: int) -> QuestObjectiveData:
	return _obj(id, desc, QuestObjectiveData.ObjectiveType.KILL, target, &"", amount)


static func _collect(id: StringName, desc: String, item: StringName, amount: int) -> QuestObjectiveData:
	return _obj(id, desc, QuestObjectiveData.ObjectiveType.COLLECT, item, item, amount)


static func _find(id: StringName, desc: String, item: StringName, amount: int) -> QuestObjectiveData:
	return _obj(id, desc, QuestObjectiveData.ObjectiveType.FIND, item, item, amount)


static func _explore(id: StringName, desc: String, area: StringName, amount: int) -> QuestObjectiveData:
	return _obj(id, desc, QuestObjectiveData.ObjectiveType.EXPLORE, area, &"", amount)


static func _deliver(
	id: StringName,
	desc: String,
	npc: StringName,
	item: StringName,
	amount: int
) -> QuestObjectiveData:
	return _obj(id, desc, QuestObjectiveData.ObjectiveType.DELIVER, npc, item, amount)


static func _obj(
	id: StringName,
	desc: String,
	otype: QuestObjectiveData.ObjectiveType,
	target: StringName,
	item: StringName,
	amount: int
) -> QuestObjectiveData:
	var objective := QuestObjectiveData.new()
	objective.id = id
	objective.description = desc
	objective.objective_type = otype
	objective.target_id = target
	objective.item_id = item
	objective.required_amount = amount
	return objective
