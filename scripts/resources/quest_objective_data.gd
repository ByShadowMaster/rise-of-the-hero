class_name QuestObjectiveData
extends Resource
## Single objective inside a quest.

enum ObjectiveType {
	KILL,
	COLLECT,
	EXPLORE,
	TALK,
	CUSTOM,
	FIND,
	DELIVER,
}

@export var id: StringName = &""
@export var description: String = ""
@export var objective_type: ObjectiveType = ObjectiveType.CUSTOM
## Enemy / area / item / NPC id depending on objective_type.
@export var target_id: StringName = &""
## Item to hand over for DELIVER (NPC is target_id). Optional alias for COLLECT/FIND.
@export var item_id: StringName = &""
@export var required_amount: int = 1
@export var is_optional: bool = false


func resolve_item_id() -> StringName:
	if item_id != &"":
		return item_id
	if (
		objective_type == ObjectiveType.COLLECT
		or objective_type == ObjectiveType.FIND
		or objective_type == ObjectiveType.DELIVER
	):
		return target_id
	return &""
