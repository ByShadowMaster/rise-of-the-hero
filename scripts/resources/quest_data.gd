class_name QuestData
extends Resource
## Quest definition used by the quest system.

enum QuestType {
	MAIN,
	SIDE,
}

enum QuestRegion {
	NONE,
	VILLAGE,
	FOREST,
	DUNGEON,
	ENDGAME,
}

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var quest_type: QuestType = QuestType.SIDE
@export var region: QuestRegion = QuestRegion.NONE
## Main campaign chapter number (0 = none / side).
@export var chapter: int = 0
@export var objectives: Array[QuestObjectiveData] = []
@export var reward_gold: int = 0
@export var reward_experience: int = 0
@export var reward_items: Array[ItemData] = []
## Extra crafted/materials granted by item id (registered or loaded).
@export var reward_item_ids: Array[StringName] = []
@export var reward_item_quantities: Array[int] = []
@export var reward_equipment_count: int = 0
@export var reward_equipment_rarity: ItemData.ItemRarity = ItemData.ItemRarity.COMMON
@export var reward_equipment_slot: EquipmentData.EquipmentSlot = EquipmentData.EquipmentSlot.WEAPON
@export var required_quests: Array[StringName] = []
@export var unlocks_area: StringName = &""
## NPC that offers / accepts turn-in for this quest (optional tag for journal).
@export var quest_giver_id: StringName = &""


static func region_label(value: QuestRegion) -> String:
	match value:
		QuestRegion.VILLAGE:
			return "Village"
		QuestRegion.FOREST:
			return "Forest"
		QuestRegion.DUNGEON:
			return "Dungeon"
		QuestRegion.ENDGAME:
			return "Endgame"
		_:
			return "Other"
