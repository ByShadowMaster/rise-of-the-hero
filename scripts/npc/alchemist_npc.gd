class_name AlchemistNpc
extends NpcBase
## Village alchemist — opens the Alchemy Table crafting station.


func _ready() -> void:
	if display_name.is_empty():
		display_name = "Alchemist"
	if npc_id == &"":
		npc_id = &"alchemist"
	if dialogue == null:
		dialogue = _build_default_dialogue()
	super._ready()


func _build_default_dialogue() -> DialogueData:
	var data := DialogueData.new()
	data.speaker_name = "Alchemist"
	var line_a := DialogueLine.new()
	line_a.text = "Brews for the living. Poisons for the cautious."
	var line_b := DialogueLine.new()
	line_b.text = "Bring wood, stone, and venom — we'll craft healing draughts."
	line_b.action = DialogueLine.Action.OPEN_CRAFTING
	line_b.action_payload = &"alchemy_table"
	data.lines = [line_a, line_b]
	return data
