class_name DialogueLine
extends Resource
## Single spoken line, optionally followed by an NPC action.

enum Action {
	NONE,
	OPEN_SHOP,
	OPEN_BLACKSMITH,
	HEAL_PLAYER,
	ACCEPT_QUEST,
	OPEN_CRAFTING,
	TURN_IN_QUEST,
}

@export_multiline var text: String = ""
@export var action: Action = Action.NONE
@export var action_payload: StringName = &""
