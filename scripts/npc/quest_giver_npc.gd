class_name QuestGiverNpc
extends NpcBase
## Dedicated village quest giver. Assign offered_quest_ids in the scene.


func _ready() -> void:
	if display_name.is_empty():
		display_name = "Villager"
	if npc_id == &"":
		npc_id = &"quest_giver"
	if dialogue == null:
		dialogue = _build_idle_dialogue()
	super._ready()


func _build_idle_dialogue() -> DialogueData:
	var data := DialogueData.new()
	data.speaker_name = display_name
	var line := DialogueLine.new()
	line.text = "Come back when you need honest work. Check your journal with J."
	data.lines = [line]
	return data
