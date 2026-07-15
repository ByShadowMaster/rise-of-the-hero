extends Node
## Codex unlock tracking for main-story lore.

signal lore_unlocked(entry_id: StringName)
signal lore_changed

var _entries: Dictionary = {} ## id -> LoreEntryData
var _unlocked: Dictionary = {} ## id -> true


func _ready() -> void:
	EventBus.quest_completed.connect(_on_quest_completed)
	EventBus.boss_defeated.connect(_on_boss_defeated)


func register_entry(entry: LoreEntryData) -> void:
	if entry == null or entry.id == &"":
		return
	_entries[entry.id] = entry
	if entry.unlocked_by_default:
		_unlocked[entry.id] = true


func is_unlocked(entry_id: StringName) -> bool:
	return _unlocked.has(entry_id)


func unlock(entry_id: StringName, silent: bool = false) -> void:
	if entry_id == &"" or not _entries.has(entry_id) or _unlocked.has(entry_id):
		return
	_unlocked[entry_id] = true
	lore_unlocked.emit(entry_id)
	lore_changed.emit()
	if not silent:
		var entry: LoreEntryData = _entries[entry_id]
		EventBus.notice.emit("◆ Codex: %s" % entry.title)


func get_entry(entry_id: StringName) -> LoreEntryData:
	return _entries.get(entry_id) as LoreEntryData


func get_unlocked_entries() -> Array[LoreEntryData]:
	var list: Array[LoreEntryData] = []
	for entry_id in _unlocked.keys():
		var entry: LoreEntryData = _entries.get(entry_id) as LoreEntryData
		if entry != null:
			list.append(entry)
	list.sort_custom(func(a: LoreEntryData, b: LoreEntryData) -> bool:
		if a.category == b.category:
			return a.title < b.title
		return a.category < b.category
	)
	return list


func get_all_entries() -> Array[LoreEntryData]:
	var list: Array[LoreEntryData] = []
	for entry in _entries.values():
		if entry is LoreEntryData:
			list.append(entry as LoreEntryData)
	list.sort_custom(func(a: LoreEntryData, b: LoreEntryData) -> bool:
		return a.title < b.title
	)
	return list


func reset() -> void:
	_unlocked.clear()
	for entry in _entries.values():
		if entry is LoreEntryData and (entry as LoreEntryData).unlocked_by_default:
			_unlocked[(entry as LoreEntryData).id] = true
	lore_changed.emit()


func write_to_save_data(data: SaveData) -> void:
	var ids: Array[StringName] = []
	for entry_id in _unlocked.keys():
		ids.append(entry_id)
	data.unlocked_lore_ids = ids


func apply_save_data(data: SaveData) -> void:
	if data == null:
		return
	_unlocked.clear()
	for entry_id in data.unlocked_lore_ids:
		if _entries.has(entry_id):
			_unlocked[entry_id] = true
	for entry in _entries.values():
		if entry is LoreEntryData and (entry as LoreEntryData).unlocked_by_default:
			_unlocked[(entry as LoreEntryData).id] = true
	lore_changed.emit()


func _on_quest_completed(quest_id: StringName) -> void:
	for entry in _entries.values():
		var lore := entry as LoreEntryData
		if lore != null and lore.unlock_on_quest == quest_id:
			unlock(lore.id)


func _on_boss_defeated(boss_id: StringName) -> void:
	for entry in _entries.values():
		var lore := entry as LoreEntryData
		if lore != null and lore.unlock_on_boss == boss_id:
			unlock(lore.id)
