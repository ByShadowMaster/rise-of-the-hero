class_name EventTravelerNpc
extends NpcBase
## Lost traveler event NPC — optional talk, never forces interaction.


func _ready() -> void:
	display_name = "Lost Traveler"
	npc_id = &"lost_traveler"
	dialogue = _build_dialogue()
	super._ready()


func _build_dialogue() -> DialogueData:
	var data := DialogueData.new()
	data.speaker_name = "Lost Traveler"
	var line_a := DialogueLine.new()
	line_a.text = "I wandered off the path after dusk. Thank the stars someone came by."
	var line_b := DialogueLine.new()
	line_b.text = "Take this for your kindness — I can find the road from here."
	data.lines = [line_a, line_b]
	return data


func on_dialogue_finished(actor: Node) -> void:
	InventoryManager.add_gold(20)
	EventBus.notice.emit("◆ The traveler shares 20g in thanks.")
	super.on_dialogue_finished(actor)
