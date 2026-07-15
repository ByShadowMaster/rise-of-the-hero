class_name LoreEntryData
extends Resource
## Codex / lore entry unlocked by story progress.

@export var id: StringName = &""
@export var title: String = ""
@export_multiline var body: String = ""
@export var category: String = "History"
## Unlocked when this quest completes (optional).
@export var unlock_on_quest: StringName = &""
## Unlocked when this boss is defeated (optional).
@export var unlock_on_boss: StringName = &""
## Unlocked at game start if true.
@export var unlocked_by_default: bool = false
