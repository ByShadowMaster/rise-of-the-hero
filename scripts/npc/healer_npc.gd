class_name HealerNpc
extends NpcBase
## Healer — restores player health.


func _ready() -> void:
	if display_name.is_empty():
		display_name = "Healer"
	if npc_id == &"":
		npc_id = &"healer"
	if dialogue == null:
		dialogue = _build_default_dialogue()
	super._ready()


func _build_default_dialogue() -> DialogueData:
	var data := DialogueData.new()
	data.speaker_name = "Healer"
	var line_a := DialogueLine.new()
	line_a.text = "You look weary. Sit a moment."
	var line_b := DialogueLine.new()
	line_b.text = "There. Your wounds are mended."
	line_b.action = DialogueLine.Action.HEAL_PLAYER
	data.lines = [line_a, line_b]
	return data
