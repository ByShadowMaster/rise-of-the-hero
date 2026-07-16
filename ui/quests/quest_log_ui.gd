extends CanvasLayer
## Quest Journal + Lore Codex with tabs, search, progress, and reward previews.

enum Tab { MAIN, SIDE, COMPLETED, LORE }

const TAB_LABELS: PackedStringArray = [
	"Main Story",
	"Side Quests",
	"Completed",
	"Lore Codex",
]

@onready var frame: PanelFrame = %PanelFrame
@onready var tab_row: HBoxContainer = %TabRow
@onready var search_edit: LineEdit = %SearchEdit
@onready var result_count: Label = %ResultCount
@onready var list_panel: PanelContainer = %ListPanel
@onready var detail_panel: PanelContainer = %DetailPanel
@onready var entry_list: VBoxContainer = %EntryList
@onready var meta_label: Label = %MetaLabel
@onready var title_label: Label = %QuestTitle
@onready var body_label: Label = %QuestBody
@onready var progress_header: HBoxContainer = %ProgressHeader
@onready var progress_percent: Label = %ProgressPercent
@onready var progress_bar: ProgressBar = %ProgressBar
@onready var objectives_title: Label = %ObjectivesTitle
@onready var objectives_box: VBoxContainer = %ObjectivesBox
@onready var rewards_title: Label = %RewardsTitle
@onready var rewards_box: VBoxContainer = %RewardsBox
@onready var lore_body: Label = %LoreBody

var _is_open: bool = false
var _tab: Tab = Tab.MAIN
var _tab_buttons: Array[Button] = []
var _listed_ids: Array[StringName] = []
var _selected_id: StringName = &""
var _search_query: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	frame.set_frame_visible(false)
	frame.set_gold_visible(false)
	frame.close_requested.connect(close)
	_style_chrome()
	_build_tabs()
	search_edit.text_changed.connect(_on_search_changed)
	EventBus.quest_accepted.connect(_on_quest_changed)
	EventBus.quest_updated.connect(_on_quest_changed)
	EventBus.quest_completed.connect(_on_quest_changed)
	LoreManager.lore_changed.connect(_on_lore_changed)


func _style_chrome() -> void:
	list_panel.add_theme_stylebox_override("panel", UiStyle.inventory_panel_style())
	detail_panel.add_theme_stylebox_override("panel", UiStyle.inventory_panel_style())
	title_label.add_theme_color_override("font_color", UiStyle.title_color())
	body_label.add_theme_color_override("font_color", UiStyle.body_color())
	meta_label.add_theme_color_override("font_color", UiStyle.gold_color())
	progress_percent.add_theme_color_override("font_color", UiStyle.muted_color())
	objectives_title.add_theme_color_override("font_color", UiStyle.gold_color())
	rewards_title.add_theme_color_override("font_color", UiStyle.gold_color())
	lore_body.add_theme_color_override("font_color", UiStyle.body_color())
	result_count.add_theme_color_override("font_color", UiStyle.muted_color())
	progress_bar.add_theme_stylebox_override("background", UiStyle.bar_bg())
	progress_bar.add_theme_stylebox_override("fill", UiStyle.bar_fill(UiStyle.xp_color()))
	progress_header.get_node("ProgressTitle").add_theme_color_override("font_color", UiStyle.gold_color())


func _build_tabs() -> void:
	for child in tab_row.get_children():
		child.queue_free()
	_tab_buttons.clear()
	for i in TAB_LABELS.size():
		var btn := Button.new()
		btn.text = TAB_LABELS[i]
		btn.toggle_mode = true
		btn.focus_mode = Control.FOCUS_ALL
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiStyle.apply_button(btn)
		btn.pressed.connect(_on_tab_pressed.bind(i))
		tab_row.add_child(btn)
		_tab_buttons.append(btn)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_quest_log"):
		toggle()
		get_viewport().set_input_as_handled()
	elif _is_open and event.is_action_pressed("ui_cancel"):
		if search_edit.has_focus():
			search_edit.release_focus()
		else:
			close()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	if _is_open:
		close()
	else:
		open()


func open() -> void:
	_is_open = true
	_apply_panel_size()
	frame.set_frame_visible(true)
	_update_title()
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


func _apply_panel_size() -> void:
	if frame.panel == null:
		return
	frame.panel.offset_left = -460.0
	frame.panel.offset_right = 460.0
	frame.panel.offset_top = -290.0
	frame.panel.offset_bottom = 290.0


func _on_tab_pressed(index: int) -> void:
	_tab = index as Tab
	_selected_id = &""
	_update_title()
	refresh()


func _update_title() -> void:
	frame.set_title("Lore Codex" if _tab == Tab.LORE else "Quest Journal")


func _on_search_changed(text: String) -> void:
	_search_query = text.strip_edges().to_lower()
	refresh()


func _on_quest_changed(quest_id: StringName) -> void:
	if quest_id != &"" and _tab != Tab.LORE:
		_selected_id = quest_id
	if _is_open:
		refresh()


func _on_lore_changed() -> void:
	if _is_open and _tab == Tab.LORE:
		refresh()


func refresh() -> void:
	for i in _tab_buttons.size():
		_tab_buttons[i].button_pressed = i == int(_tab)
	_rebuild_list()
	if _listed_ids.is_empty():
		_show_empty()
		return
	if _selected_id == &"" or not _listed_ids.has(_selected_id):
		_selected_id = _listed_ids[0]
	_show_selected()


func _rebuild_list() -> void:
	for child in entry_list.get_children():
		child.queue_free()
	_listed_ids.clear()

	var entries: Array = _collect_entries()
	result_count.text = str(entries.size())
	if entries.is_empty():
		var empty := Label.new()
		empty.text = _empty_list_message()
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.add_theme_color_override("font_color", UiStyle.muted_color())
		empty.add_theme_font_size_override("font_size", 12)
		entry_list.add_child(empty)
		return

	for entry in entries:
		var id: StringName = entry["id"]
		_listed_ids.append(id)
		var wrap := VBoxContainer.new()
		wrap.add_theme_constant_override("separation", 2)
		wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL

		var btn := Button.new()
		btn.toggle_mode = true
		btn.button_pressed = id == _selected_id
		btn.focus_mode = Control.FOCUS_ALL
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.text = String(entry["label"])
		UiStyle.apply_button(btn)
		if bool(entry.get("done", false)):
			btn.modulate = Color(0.75, 0.75, 0.7, 1.0)
		btn.pressed.connect(_on_entry_pressed.bind(id))
		wrap.add_child(btn)

		if _tab == Tab.MAIN or _tab == Tab.SIDE:
			var ratio: float = float(entry.get("progress", 0.0))
			var bar := ProgressBar.new()
			bar.max_value = 1.0
			bar.value = ratio
			bar.show_percentage = false
			bar.custom_minimum_size = Vector2(0, 4)
			bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bar.add_theme_stylebox_override("background", UiStyle.bar_bg())
			bar.add_theme_stylebox_override("fill", UiStyle.bar_fill(UiStyle.xp_color()))
			wrap.add_child(bar)

		entry_list.add_child(wrap)


func _collect_entries() -> Array:
	var result: Array = []
	match _tab:
		Tab.MAIN:
			for quest in QuestManager.get_active_quests_of_type(QuestData.QuestType.MAIN):
				if _matches_search_quest(quest):
					result.append(_quest_entry(quest, false))
		Tab.SIDE:
			for quest in QuestManager.get_active_quests_of_type(QuestData.QuestType.SIDE):
				if _matches_search_quest(quest):
					result.append(_quest_entry(quest, false))
		Tab.COMPLETED:
			for quest in QuestManager.get_completed_quests():
				if _matches_search_quest(quest):
					result.append(_quest_entry(quest, true))
		Tab.LORE:
			for lore in LoreManager.get_unlocked_entries():
				if _matches_search_lore(lore):
					result.append({
						"id": lore.id,
						"label": "%s · %s" % [lore.category, lore.title],
						"done": false,
						"progress": 1.0,
					})
	return result


func _quest_entry(quest: QuestData, done: bool) -> Dictionary:
	var prefix := ""
	if quest.quest_type == QuestData.QuestType.MAIN and quest.chapter > 0:
		prefix = "Ch%d · " % quest.chapter
	elif quest.region != QuestData.QuestRegion.NONE:
		prefix = "%s · " % QuestData.region_label(quest.region)
	var ratio := 1.0 if done else QuestManager.get_quest_progress_ratio(quest.id)
	var pct := int(round(ratio * 100.0))
	return {
		"id": quest.id,
		"label": "%s%s  %d%%" % [prefix, quest.display_name, pct] if not done else "%s%s" % [prefix, quest.display_name],
		"done": done,
		"progress": ratio,
	}


func _matches_search_quest(quest: QuestData) -> bool:
	if _search_query.is_empty():
		return true
	var hay := "%s %s %s" % [quest.display_name, quest.description, QuestData.region_label(quest.region)]
	return hay.to_lower().contains(_search_query)


func _matches_search_lore(entry: LoreEntryData) -> bool:
	if _search_query.is_empty():
		return true
	var hay := "%s %s %s" % [entry.title, entry.category, entry.body]
	return hay.to_lower().contains(_search_query)


func _empty_list_message() -> String:
	if not _search_query.is_empty():
		return "No results for \"%s\"." % search_edit.text.strip_edges()
	match _tab:
		Tab.MAIN:
			return "No active main story quests.\nSpeak with the Village Elder."
		Tab.SIDE:
			return "No active side quests."
		Tab.COMPLETED:
			return "No completed quests yet."
		Tab.LORE:
			return "Codex entries unlock as you progress the story."
		_:
			return "Nothing here."


func _on_entry_pressed(entry_id: StringName) -> void:
	_selected_id = entry_id
	refresh()


func _show_empty() -> void:
	meta_label.text = ""
	title_label.text = TAB_LABELS[int(_tab)]
	body_label.text = _empty_list_message()
	_set_quest_widgets_visible(false)
	lore_body.visible = false
	lore_body.text = ""


func _set_quest_widgets_visible(visible_value: bool) -> void:
	progress_header.visible = visible_value
	progress_bar.visible = visible_value
	objectives_title.visible = visible_value
	objectives_box.visible = visible_value
	rewards_title.visible = visible_value
	rewards_box.visible = visible_value


func _show_selected() -> void:
	if _tab == Tab.LORE:
		_show_lore(_selected_id)
	else:
		_show_quest(_selected_id)


func _show_lore(entry_id: StringName) -> void:
	_set_quest_widgets_visible(false)
	lore_body.visible = true
	var entry := LoreManager.get_entry(entry_id)
	if entry == null:
		meta_label.text = "LORE"
		title_label.text = String(entry_id)
		body_label.text = ""
		lore_body.text = ""
		return
	meta_label.text = "LORE  ·  %s" % entry.category.to_upper()
	title_label.text = entry.title
	body_label.text = ""
	lore_body.text = entry.body


func _show_quest(quest_id: StringName) -> void:
	lore_body.visible = false
	lore_body.text = ""
	_set_quest_widgets_visible(true)
	var quest: QuestData = QuestManager.get_quest(quest_id)
	if quest == null:
		quest = QuestManager.active_quests.get(quest_id)
	if quest == null:
		meta_label.text = ""
		title_label.text = String(quest_id)
		body_label.text = ""
		_clear_box(objectives_box)
		_clear_box(rewards_box)
		return

	var completed: bool = QuestManager.is_completed(quest_id)
	var type_label := "Main Story" if quest.quest_type == QuestData.QuestType.MAIN else "Side Quest"
	var region := QuestData.region_label(quest.region)
	var chapter := ""
	if quest.chapter > 0:
		chapter = "  ·  Chapter %d" % quest.chapter
	meta_label.text = "%s  ·  %s%s%s" % [
		type_label.to_upper(),
		region.to_upper(),
		chapter,
		"  ·  COMPLETE" if completed else "",
	]
	title_label.text = quest.display_name
	body_label.text = quest.description

	var ratio: float = QuestManager.get_quest_progress_ratio(quest_id)
	progress_bar.value = ratio
	progress_percent.text = "%d%%" % int(round(ratio * 100.0))
	progress_header.visible = true
	progress_bar.visible = true

	_rebuild_objectives(quest, quest_id, completed)
	_rebuild_rewards(quest)


func _rebuild_objectives(quest: QuestData, quest_id: StringName, completed: bool) -> void:
	_clear_box(objectives_box)
	for objective in quest.objectives:
		if objective == null:
			continue
		var progress: int = 0
		if QuestManager.objective_progress.has(quest_id):
			progress = int(QuestManager.objective_progress[quest_id].get(objective.id, 0))
		var required: int = maxi(1, objective.required_amount)
		var done: bool = completed or progress >= required
		var clamped: int = mini(progress, required)

		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 2)
		var header := HBoxContainer.new()
		var mark := Label.new()
		mark.text = "✓" if done else "○"
		mark.add_theme_color_override(
			"font_color",
			UiStyle.compare_up_color() if done else UiStyle.muted_color()
		)
		mark.custom_minimum_size = Vector2(18, 0)
		var desc := Label.new()
		desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.text = objective.description
		desc.add_theme_color_override(
			"font_color",
			UiStyle.body_color() if not done else UiStyle.muted_color()
		)
		desc.add_theme_font_size_override("font_size", 13)
		var count := Label.new()
		count.text = "%d/%d" % [clamped, required]
		count.add_theme_color_override("font_color", UiStyle.muted_color())
		count.add_theme_font_size_override("font_size", 12)
		header.add_child(mark)
		header.add_child(desc)
		header.add_child(count)
		row.add_child(header)

		var bar := ProgressBar.new()
		bar.max_value = float(required)
		bar.value = float(clamped)
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 6)
		bar.add_theme_stylebox_override("background", UiStyle.bar_bg())
		bar.add_theme_stylebox_override(
			"fill",
			UiStyle.bar_fill(UiStyle.compare_up_color() if done else UiStyle.xp_color())
		)
		row.add_child(bar)
		if objective.is_optional:
			var opt := Label.new()
			opt.text = "Optional"
			opt.add_theme_font_size_override("font_size", 10)
			opt.add_theme_color_override("font_color", UiStyle.muted_color())
			row.add_child(opt)
		objectives_box.add_child(row)


func _rebuild_rewards(quest: QuestData) -> void:
	_clear_box(rewards_box)
	var any := false
	if quest.reward_experience > 0:
		_add_reward_chip("%d XP" % quest.reward_experience, UiStyle.xp_color())
		any = true
	if quest.reward_gold > 0:
		_add_reward_chip("%d Gold" % quest.reward_gold, UiStyle.gold_color())
		any = true
	for i in quest.reward_item_ids.size():
		var item: ItemData = InventoryManager.get_item(quest.reward_item_ids[i])
		var qty: int = 1
		if i < quest.reward_item_quantities.size():
			qty = maxi(1, quest.reward_item_quantities[i])
		if item != null:
			_add_reward_chip("%s ×%d" % [item.display_name, qty], ItemData.get_rarity_color(item))
			any = true
		else:
			_add_reward_chip("%s ×%d" % [String(quest.reward_item_ids[i]), qty], UiStyle.body_color())
			any = true
	for item in quest.reward_items:
		if item == null:
			continue
		_add_reward_chip(item.display_name, ItemData.get_rarity_color(item))
		any = true
	if quest.reward_equipment_count > 0:
		_add_reward_chip(
			"%s %s ×%d" % [
				ItemData.rarity_label(quest.reward_equipment_rarity),
				EquipmentData.slot_label(quest.reward_equipment_slot),
				quest.reward_equipment_count,
			],
			ItemData.rarity_color(quest.reward_equipment_rarity)
		)
		any = true
	if not any:
		var none := Label.new()
		none.text = "No material rewards"
		none.add_theme_color_override("font_color", UiStyle.muted_color())
		none.add_theme_font_size_override("font_size", 12)
		rewards_box.add_child(none)


func _add_reward_chip(text: String, color: Color) -> void:
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override("panel", UiStyle.hud_chip_style())
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", 12)
	chip.add_child(label)
	rewards_box.add_child(chip)


func _clear_box(box: VBoxContainer) -> void:
	for child in box.get_children():
		child.queue_free()
