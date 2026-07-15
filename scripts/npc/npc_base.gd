class_name NpcBase
extends CharacterBody3D
## Reusable interactable NPC. Press E to open dialogue.

signal interaction_started(actor: Node)
signal dialogue_completed(actor: Node)

@export var npc_id: StringName = &""
@export var display_name: String = ""
@export var dialogue: DialogueData
@export_multiline var fallback_greeting: String = "Hello, traveler."
## Side quests this NPC can offer and accept turn-ins for.
@export var offered_quest_ids: Array[StringName] = []

@onready var interactable: InteractableComponent = $InteractableComponent

var _current_actor: Node = null
var _pending_action: DialogueLine.Action = DialogueLine.Action.NONE
var _pending_craft_station: CraftingRecipeData.Station = CraftingRecipeData.Station.BLACKSMITH_FORGE


func _ready() -> void:
	add_to_group("npc")
	if interactable == null:
		push_error("%s missing InteractableComponent" % name)
		return
	interactable.prompt_text = "Talk (%s)" % display_name if not display_name.is_empty() else "Talk"
	interactable.interacted.connect(_on_interacted)
	_refresh_name_label()


func _refresh_name_label() -> void:
	var name_label := get_node_or_null("NameLabel")
	if name_label is Label3D and not display_name.is_empty():
		(name_label as Label3D).text = display_name


func _on_interacted(actor: Node) -> void:
	if GameManager.current_state != GameManager.GameState.PLAYING:
		return
	_current_actor = actor
	_pending_action = DialogueLine.Action.NONE
	interaction_started.emit(actor)
	_start_dialogue(actor)


func _start_dialogue(_actor: Node) -> void:
	var data := _resolve_dialogue()
	EventBus.dialogue_started.emit(self, data)


func _resolve_dialogue() -> DialogueData:
	var quest_dialogue := QuestDialogueBuilder.build(self)
	if quest_dialogue != null:
		return quest_dialogue
	if dialogue != null and not dialogue.lines.is_empty():
		if dialogue.speaker_name.is_empty():
			dialogue.speaker_name = display_name
		return dialogue
	var generated := DialogueData.new()
	generated.speaker_name = display_name
	var line := DialogueLine.new()
	line.text = fallback_greeting if not fallback_greeting.is_empty() else "..."
	generated.lines.append(line)
	return generated


func on_dialogue_line_action(line: DialogueLine, actor: Node) -> void:
	if line == null:
		return
	match line.action:
		DialogueLine.Action.HEAL_PLAYER:
			_heal_actor(actor)
		DialogueLine.Action.ACCEPT_QUEST:
			var quest_id := line.action_payload
			if quest_id == &"":
				quest_id = &"main_ch1_seal_of_the_forest"
			if QuestManager.accept_quest(quest_id):
				pass
			elif QuestManager.is_active(quest_id):
				EventBus.notice.emit("Quest already underway.")
			elif QuestManager.is_completed(quest_id):
				EventBus.notice.emit("You have already completed this quest.")
		DialogueLine.Action.TURN_IN_QUEST:
			var turn_id := line.action_payload
			if turn_id != &"":
				QuestManager.try_turn_in(turn_id, npc_id)
		DialogueLine.Action.OPEN_SHOP, DialogueLine.Action.OPEN_BLACKSMITH, DialogueLine.Action.OPEN_CRAFTING:
			_pending_action = line.action
			if line.action == DialogueLine.Action.OPEN_CRAFTING:
				_pending_craft_station = _station_from_payload(line.action_payload)
		_:
			pass


func on_dialogue_finished(actor: Node) -> void:
	match _pending_action:
		DialogueLine.Action.OPEN_SHOP:
			_request_shop()
		DialogueLine.Action.OPEN_BLACKSMITH:
			_request_blacksmith()
		DialogueLine.Action.OPEN_CRAFTING:
			_request_crafting(_pending_craft_station)
		_:
			pass
	_pending_action = DialogueLine.Action.NONE
	_pending_craft_station = CraftingRecipeData.Station.BLACKSMITH_FORGE
	dialogue_completed.emit(actor)
	EventBus.dialogue_finished.emit(self)
	_current_actor = null


func _heal_actor(actor: Node) -> void:
	if actor is PlayerController:
		var player := actor as PlayerController
		if player.health != null:
			player.health.reset_health()


func _request_shop() -> void:
	pass


func _request_blacksmith() -> void:
	pass


func _request_crafting(station: CraftingRecipeData.Station) -> void:
	EventBus.crafting_requested.emit(int(station))


func _station_from_payload(payload: StringName) -> CraftingRecipeData.Station:
	match String(payload):
		"alchemy", "alchemy_table":
			return CraftingRecipeData.Station.ALCHEMY_TABLE
		_:
			return CraftingRecipeData.Station.BLACKSMITH_FORGE
