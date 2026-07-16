class_name MainStoryCatalog
extends RefCounted
## Registers the five-chapter main campaign. Chain via required_quests.


static func register_all() -> void:
	_ch1()
	_ch2()
	_ch3()
	_ch4()
	_ch5()


static func _ch1() -> void:
	_q(
		&"main_ch1_seal_of_the_forest",
		"Chapter I: Seal of the Forest",
		"Centuries ago the Demon King was defeated and his soul sealed in four fragments. The Village Elder fears the first seal — guarded by the Forest Guardian — is failing. Travel north, thin the beasts of the Great Forest, and claim the Verdant Fragment.",
		1,
		QuestData.QuestRegion.FOREST,
		&"village_elder",
		[
			_explore(&"obj_village", "Hear the Elder's warning in the Village", &"village", 1),
			_explore(&"obj_forest", "Travel north into the Great Forest", &"forest", 1),
			_kill(&"obj_beasts", "Defeat forest beasts (Slimes or Wolves)", &"", 5),
			_kill(&"obj_boss", "Defeat the Forest Guardian and claim the Verdant Fragment", &"forest_guardian", 1),
		],
		120, 140,
		[&"health_potion"], [2],
		&"cave",
		[]
	)


static func _ch2() -> void:
	_q(
		&"main_ch2_webs_of_the_deep",
		"Chapter II: Webs of the Deep",
		"The Verdant Fragment warms in your pack. The Elder speaks of the Ancient Cave to the east — a nest where the Spider Queen cocoons the Venom Fragment. Descend, endure her brood, and pry the second seal free.",
		2,
		QuestData.QuestRegion.DUNGEON,
		&"village_elder",
		[
			_explore(&"obj_cave", "Enter the Ancient Cave", &"cave", 1),
			_kill(&"obj_boss", "Defeat the Spider Queen and claim the Venom Fragment", &"spider_queen", 1),
		],
		160, 200,
		[&"greater_health_potion", &"spider_venom"], [1, 2],
		&"ruins",
		[&"main_ch1_seal_of_the_forest"]
	)


static func _ch3() -> void:
	_q(
		&"main_ch3_ashen_crown",
		"Chapter III: The Ashen Crown",
		"Two fragments hum in uneasy chorus. Beyond the forest lie the Ruined Kingdom, where the Ancient Knight still kneels before a dead throne — sworn to guard the Ashen Fragment until the world ends.",
		3,
		QuestData.QuestRegion.DUNGEON,
		&"village_elder",
		[
			_explore(&"obj_ruins", "Reach the Ruined Kingdom", &"ruins", 1),
			_kill(&"obj_boss", "Defeat the Ancient Knight and claim the Ashen Fragment", &"ancient_knight", 1),
		],
		220, 280,
		[&"iron_ore", &"ancient_bone"], [4, 2],
		&"corrupted",
		[&"main_ch2_webs_of_the_deep"]
	)


static func _ch4() -> void:
	_q(
		&"main_ch4_general_of_ruin",
		"Chapter IV: General of Ruin",
		"Corruption bleeds across the north. The Demon General marshals the broken seal's power in the Corrupted Lands, clutching the Abyssal Fragment. Break his legion and take the fourth seal.",
		4,
		QuestData.QuestRegion.ENDGAME,
		&"village_elder",
		[
			_explore(&"obj_corrupted", "Enter the Corrupted Lands", &"corrupted", 1),
			_kill(&"obj_boss", "Defeat the Demon General and claim the Abyssal Fragment", &"demon_general", 1),
		],
		280, 360,
		[&"demon_crystal", &"greater_health_potion"], [1, 2],
		&"",
		[&"main_ch3_ashen_crown"]
	)


static func _ch5() -> void:
	_q(
		&"main_ch5_rise_of_the_hero",
		"Chapter V: Rise of the Hero",
		"Four fragments reunite. The Demon Castle opens — and within its black heart the Demon King stirs, hungry to reclaim a world that forgot his name. Carry the seals into the throne hall and end the cycle.",
		5,
		QuestData.QuestRegion.ENDGAME,
		&"village_elder",
		[
			_explore(&"obj_castle", "Enter the Demon Castle", &"demon_castle", 1),
			_kill(&"obj_boss", "Defeat the Demon King", &"demon_king", 1),
		],
		500, 600,
		[&"greater_health_potion", &"demon_crystal", &"forest_essence"], [5, 1, 1],
		&"",
		[&"main_ch4_general_of_ruin"]
	)


static func _q(
	id: StringName,
	display_name: String,
	description: String,
	chapter: int,
	region: QuestData.QuestRegion,
	giver: StringName,
	objectives: Array,
	gold: int,
	xp: int,
	reward_ids: Array,
	reward_qtys: Array,
	unlocks: StringName,
	required: Array
) -> void:
	var quest := QuestData.new()
	quest.id = id
	quest.display_name = display_name
	quest.description = description
	quest.quest_type = QuestData.QuestType.MAIN
	quest.region = region
	quest.chapter = chapter
	quest.quest_giver_id = giver
	quest.reward_gold = gold
	quest.reward_experience = xp
	quest.unlocks_area = unlocks
	var objs: Array[QuestObjectiveData] = []
	for objective in objectives:
		if objective is QuestObjectiveData:
			objs.append(objective as QuestObjectiveData)
	quest.objectives = objs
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
	return _obj(id, desc, QuestObjectiveData.ObjectiveType.KILL, target, amount)


static func _explore(id: StringName, desc: String, area: StringName, amount: int) -> QuestObjectiveData:
	return _obj(id, desc, QuestObjectiveData.ObjectiveType.EXPLORE, area, amount)


static func _obj(
	id: StringName,
	desc: String,
	otype: QuestObjectiveData.ObjectiveType,
	target: StringName,
	amount: int
) -> QuestObjectiveData:
	var objective := QuestObjectiveData.new()
	objective.id = id
	objective.description = desc
	objective.objective_type = otype
	objective.target_id = target
	objective.required_amount = amount
	return objective
