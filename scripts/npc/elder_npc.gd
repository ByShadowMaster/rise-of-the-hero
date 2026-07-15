class_name ElderNpc
extends NpcBase
## Village Elder — main campaign guide across five chapters.

const CH1 := &"main_ch1_seal_of_the_forest"
const CH2 := &"main_ch2_webs_of_the_deep"
const CH3 := &"main_ch3_ashen_crown"
const CH4 := &"main_ch4_general_of_ruin"
const CH5 := &"main_ch5_rise_of_the_hero"
const CHAPTER_ORDER: Array[StringName] = [CH1, CH2, CH3, CH4, CH5]


func _ready() -> void:
	if display_name.is_empty():
		display_name = "Village Elder"
	if npc_id == &"":
		npc_id = &"village_elder"
	offered_quest_ids = [CH2, CH3, CH4, CH5]
	if dialogue == null:
		dialogue = _build_ch1_dialogue()
	super._ready()


func _resolve_dialogue() -> DialogueData:
	if QuestManager.can_accept(CH1):
		return _build_ch1_dialogue()
	if QuestManager.is_active(CH1):
		return _active_dialogue(
			"The Great Forest keeps the first seal. Defeat its beasts, then the Forest Guardian. Your journal (J) remembers the charge."
		)
	for quest_id in CHAPTER_ORDER:
		if QuestManager.can_turn_in(quest_id, npc_id):
			return QuestDialogueBuilder.build(self)
	for quest_id in [CH2, CH3, CH4, CH5]:
		if QuestManager.can_accept(quest_id):
			return _offer_chapter_dialogue(quest_id)
	for quest_id in CHAPTER_ORDER:
		if QuestManager.is_active(quest_id):
			var quest := QuestManager.get_quest(quest_id)
			var tip := quest.description if quest != null else "Press on. The seals must not reunite under him."
			return _active_dialogue(tip)
	if QuestManager.is_completed(CH5):
		return _active_dialogue(
			"The night has passed. Songs will name you someday — for now, rest by our fire, Hero of the Seals."
		)
	return _active_dialogue(
		"Four fragments. Four guardians. When the castle opens, do not look away."
	)


func _build_ch1_dialogue() -> DialogueData:
	var data := DialogueData.new()
	data.speaker_name = "Village Elder"
	var line_a := DialogueLine.new()
	line_a.text = "Hace siglos the Demon King fell — yet his soul was only sealed. Four Key Fragments. Four guardians."
	var line_b := DialogueLine.new()
	line_b.text = "The seal cracks. The Forest Guardian still holds the Verdant Fragment north of here. If it falls without a hero's hand, the King wakes unchecked."
	var line_c := DialogueLine.new()
	line_c.text = "You are the one the old songs promised. Take Chapter I — and open your journal with J."
	line_c.action = DialogueLine.Action.ACCEPT_QUEST
	line_c.action_payload = CH1
	data.lines = [line_a, line_b, line_c]
	return data


func _offer_chapter_dialogue(quest_id: StringName) -> DialogueData:
	var quest := QuestManager.get_quest(quest_id)
	var data := DialogueData.new()
	data.speaker_name = "Village Elder"
	var line_a := DialogueLine.new()
	line_a.text = "Another fragment stirs. Listen well."
	var line_b := DialogueLine.new()
	if quest != null:
		line_b.text = "%s" % quest.description
	else:
		line_b.text = "The road continues north of fear."
	line_b.action = DialogueLine.Action.ACCEPT_QUEST
	line_b.action_payload = quest_id
	data.lines = [line_a, line_b]
	return data


func _active_dialogue(text: String) -> DialogueData:
	var data := DialogueData.new()
	data.speaker_name = "Village Elder"
	var line := DialogueLine.new()
	line.text = text
	data.lines = [line]
	return data
