extends CanvasLayer
## Quest Journal + Codex (lore). Toggle with J.

@onready var frame: PanelFrame = %PanelFrame
@onready var quest_list: ItemList = %QuestList
@onready var title_label: Label = %QuestTitle
@onready var body_label: Label = %QuestBody
@onready var objectives_label: Label = %ObjectivesLabel
@onready var rewards_label: Label = %RewardsLabel
@onready var mode_quests_button: Button = %ModeQuests
@onready var mode_lore_button: Button = %ModeLore

var _is_open: bool = false
var _listed_ids: Array[StringName] = []
var _selected_quest_id: StringName = &""
var _selected_lore_id: StringName = &""
var _mode: StringName = &"quests" ## quests | lore


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	frame.set_frame_visible(false)
	frame.set_gold_visible(false)
	frame.close_requested.connect(close)
	title_label.add_theme_color_override("font_color", UiStyle.title_color())
	body_label.add_theme_color_override("font_color", UiStyle.body_color())
	objectives_label.add_theme_color_override("font_color", UiStyle.body_color())
	rewards_label.add_theme_color_override("font_color", UiStyle.gold_color())
	quest_list.item_selected.connect(_on_list_selected)
	mode_quests_button.pressed.connect(func() -> void: _set_mode(&"quests"))
	mode_lore_button.pressed.connect(func() -> void: _set_mode(&"lore"))
	UiStyle.apply_button(mode_quests_button)
	UiStyle.apply_button(mode_lore_button)
	EventBus.quest_accepted.connect(_on_quest_changed)
	EventBus.quest_updated.connect(_on_quest_changed)
	EventBus.quest_completed.connect(_on_quest_changed)
	LoreManager.lore_changed.connect(_on_lore_changed)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_quest_log"):
		toggle()
		get_viewport().set_input_as_handled()
	elif _is_open and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	if _is_open:
		close()
	else:
		open()


func open() -> void:
	_is_open = true
	frame.set_title("Quest Journal")
	frame.set_frame_visible(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if GameManager.current_state == GameManager.GameState.PLAYING:
		GameManager.current_state = GameManager.GameState.DIALOGUE
	refresh()


func close() -> void:
	_is_open = false
	frame.set_frame_visible(false)
	if GameManager.current_state == GameManager.GameState.DIALOGUE:
		GameManager.current_state = GameManager.GameState.PLAYING
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _set_mode(mode: StringName) -> void:
	_mode = mode
	frame.set_title("Quest Journal" if mode == &"quests" else "Codex")
	refresh()


func _on_quest_changed(quest_id: StringName) -> void:
	if quest_id != &"":
		_selected_quest_id = quest_id
	if _is_open and _mode == &"quests":
		refresh()


func _on_lore_changed() -> void:
	if _is_open and _mode == &"lore":
		refresh()


func refresh() -> void:
	if _mode == &"lore":
		_refresh_lore()
	else:
		_refresh_quests()


func _refresh_quests() -> void:
	var previous_selected: StringName = _selected_quest_id
	quest_list.clear()
	_listed_ids.clear()
	rewards_label.visible = true
	objectives_label.visible = true
	quest_list.add_item("--- Active ---")
	quest_list.set_item_disabled(quest_list.item_count - 1, true)
	for quest_id in QuestManager.active_quests.keys():
		var quest: QuestData = QuestManager.active_quests[quest_id]
		_listed_ids.append(quest_id)
		quest_list.add_item(_list_label(quest, false))
	quest_list.add_item("--- Completed ---")
	quest_list.set_item_disabled(quest_list.item_count - 1, true)
	for quest_id in QuestManager.completed_quest_ids:
		var quest: QuestData = QuestManager.get_quest(quest_id)
		_listed_ids.append(quest_id)
		quest_list.add_item(_list_label(quest, true) if quest else "%s (Done)" % String(quest_id))
	if _listed_ids.is_empty():
		_selected_quest_id = &""
		title_label.text = "No quests"
		body_label.text = "Speak with the Village Elder to begin the main campaign."
		objectives_label.text = ""
		rewards_label.text = ""
		return
	var select_id: StringName = previous_selected
	if select_id == &"" or not _listed_ids.has(select_id):
		select_id = _listed_ids[0]
	_select_listed_id(select_id)


func _refresh_lore() -> void:
	quest_list.clear()
	_listed_ids.clear()
	rewards_label.visible = false
	objectives_label.visible = true
	var unlocked := LoreManager.get_unlocked_entries()
	if unlocked.is_empty():
		title_label.text = "Codex"
		body_label.text = "Story lore unlocks as you progress the main campaign."
		objectives_label.text = ""
		return
	var last_category := ""
	for entry in unlocked:
		if entry.category != last_category:
			quest_list.add_item("--- %s ---" % entry.category)
			quest_list.set_item_disabled(quest_list.item_count - 1, true)
			last_category = entry.category
		_listed_ids.append(entry.id)
		quest_list.add_item(entry.title)
	var select_id := _selected_lore_id
	if select_id == &"" or not _listed_ids.has(select_id):
		select_id = _listed_ids[0]
	_select_listed_id(select_id)


func _select_listed_id(entry_id: StringName) -> void:
	var entry_index: int = _listed_ids.find(entry_id)
	if entry_index < 0:
		return
	var list_index: int = -1
	var seen: int = -1
	for i in quest_list.item_count:
		if quest_list.is_item_disabled(i):
			continue
		seen += 1
		if seen == entry_index:
			list_index = i
			break
	if list_index >= 0:
		quest_list.select(list_index)
		_show_listed(entry_id)


func _on_list_selected(list_index: int) -> void:
	if quest_list.is_item_disabled(list_index):
		return
	var entry_index: int = -1
	for i in list_index + 1:
		if not quest_list.is_item_disabled(i):
			entry_index += 1
	if entry_index < 0 or entry_index >= _listed_ids.size():
		return
	_show_listed(_listed_ids[entry_index])


func _show_listed(entry_id: StringName) -> void:
	if _mode == &"lore":
		_show_lore(entry_id)
	else:
		_show_quest(entry_id)


func _show_lore(entry_id: StringName) -> void:
	_selected_lore_id = entry_id
	var entry := LoreManager.get_entry(entry_id)
	if entry == null:
		title_label.text = String(entry_id)
		body_label.text = ""
		objectives_label.text = ""
		return
	title_label.text = entry.title
	body_label.text = "[%s]" % entry.category
	objectives_label.text = entry.body


func _show_quest(quest_id: StringName) -> void:
	_selected_quest_id = quest_id
	var quest: QuestData = QuestManager.get_quest(quest_id)
	if quest == null:
		quest = QuestManager.active_quests.get(quest_id)
	if quest == null:
		title_label.text = String(quest_id)
		body_label.text = ""
		objectives_label.text = ""
		rewards_label.text = ""
		return
	var completed: bool = QuestManager.is_completed(quest_id)
	var region := QuestData.region_label(quest.region)
	var type_label := "Main" if quest.quest_type == QuestData.QuestType.MAIN else "Side"
	var chapter_label := ""
	if quest.chapter > 0:
		chapter_label = " · Chapter %d" % quest.chapter
	title_label.text = quest.display_name + (" — Complete" if completed else "")
	body_label.text = "[%s · %s%s]\n%s" % [type_label, region, chapter_label, quest.description]
	var obj_lines: PackedStringArray = PackedStringArray()
	obj_lines.append("OBJECTIVES")
	for objective in quest.objectives:
		if objective == null:
			continue
		var progress: int = 0
		if QuestManager.objective_progress.has(quest_id):
			progress = int(QuestManager.objective_progress[quest_id].get(objective.id, 0))
		var done: bool = completed or progress >= objective.required_amount
		var mark: String = "[x]" if done else "[ ]"
		obj_lines.append(
			"%s %s (%d/%d)" % [
				mark,
				objective.description,
				mini(progress, objective.required_amount),
				objective.required_amount,
			]
		)
	objectives_label.text = "\n".join(obj_lines)
	var reward_bits: PackedStringArray = PackedStringArray()
	if quest.reward_experience > 0:
		reward_bits.append("%d XP" % quest.reward_experience)
	if quest.reward_gold > 0:
		reward_bits.append("%dg" % quest.reward_gold)
	for i in quest.reward_item_ids.size():
		var resolved: ItemData = InventoryManager.get_item(quest.reward_item_ids[i])
		var qty: int = 1
		if i < quest.reward_item_quantities.size():
			qty = maxi(1, quest.reward_item_quantities[i])
		if resolved != null:
			reward_bits.append("%s x%d" % [resolved.display_name, qty])
	rewards_label.text = "REWARDS\n%s" % (", ".join(reward_bits) if not reward_bits.is_empty() else "None")


func _list_label(quest: QuestData, done: bool) -> String:
	if quest == null:
		return "Quest"
	var prefix := ""
	if quest.quest_type == QuestData.QuestType.MAIN and quest.chapter > 0:
		prefix = "Ch%d " % quest.chapter
	elif quest.region != QuestData.QuestRegion.NONE:
		prefix = "[%s] " % QuestData.region_label(quest.region)
	var suffix := " (Done)" if done else ""
	return "%s%s%s" % [prefix, quest.display_name, suffix]
