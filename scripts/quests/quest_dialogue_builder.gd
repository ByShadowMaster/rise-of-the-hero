class_name QuestDialogueBuilder
extends RefCounted
## Builds accept / turn-in dialogue for NPCs that offer side quests.


static func build(npc: NpcBase) -> DialogueData:
	if npc == null or npc.offered_quest_ids.is_empty():
		return null
	var speaker := npc.display_name if not npc.display_name.is_empty() else "Villager"
	for quest_id in npc.offered_quest_ids:
		if QuestManager.can_turn_in(quest_id, npc.npc_id):
			return _turn_in_dialogue(speaker, quest_id)
	for quest_id in npc.offered_quest_ids:
		if QuestManager.can_accept(quest_id):
			return _offer_dialogue(speaker, quest_id)
	# In-progress quests do not block shop / craft / heal dialogue.
	return null


static func _offer_dialogue(speaker: String, quest_id: StringName) -> DialogueData:
	var quest := QuestManager.get_quest(quest_id)
	var data := DialogueData.new()
	data.speaker_name = speaker
	var line_a := DialogueLine.new()
	line_a.text = _offer_intro(quest)
	var line_b := DialogueLine.new()
	line_b.text = _offer_body(quest)
	line_b.action = DialogueLine.Action.ACCEPT_QUEST
	line_b.action_payload = quest_id
	data.lines = [line_a, line_b]
	return data


static func _turn_in_dialogue(speaker: String, quest_id: StringName) -> DialogueData:
	var quest := QuestManager.get_quest(quest_id)
	var data := DialogueData.new()
	data.speaker_name = speaker
	var line_a := DialogueLine.new()
	line_a.text = "You've returned. Let's settle your task."
	var line_b := DialogueLine.new()
	var name_text := quest.display_name if quest != null else String(quest_id)
	line_b.text = "Quest complete: %s. Well done." % name_text
	line_b.action = DialogueLine.Action.TURN_IN_QUEST
	line_b.action_payload = quest_id
	data.lines = [line_a, line_b]
	return data


static func _in_progress_dialogue(speaker: String, quest_id: StringName) -> DialogueData:
	var quest := QuestManager.get_quest(quest_id)
	var data := DialogueData.new()
	data.speaker_name = speaker
	var line := DialogueLine.new()
	var desc := "Keep at it — check your journal (J) for details."
	if quest != null and not quest.description.is_empty():
		desc = "Still working on \"%s\"? %s" % [quest.display_name, _first_incomplete(quest)]
	line.text = desc
	data.lines = [line]
	return data


static func _offer_intro(quest: QuestData) -> String:
	if quest == null:
		return "I have a job that needs a steady hand."
	var region := QuestData.region_label(quest.region)
	return "A %s task: \"%s\"." % [region, quest.display_name]


static func _offer_body(quest: QuestData) -> String:
	if quest == null:
		return "Will you take it? Progress tracks in your journal."
	var tip := quest.description if not quest.description.is_empty() else "Help me with this."
	return "%s Accept the job to begin." % tip


static func _first_incomplete(quest: QuestData) -> String:
	if quest == null:
		return ""
	for objective in quest.objectives:
		if objective == null or objective.is_optional:
			continue
		var current: int = int(
			QuestManager.objective_progress.get(quest.id, {}).get(objective.id, 0)
		)
		if current < objective.required_amount:
			return objective.description
	return "You may be ready to turn it in."
