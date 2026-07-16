class_name BlacksmithNpc
extends NpcBase
## Blacksmith — forge crafting plus optional gold upgrade path.

var service: BlacksmithService = BlacksmithService.new()


func _ready() -> void:
	if display_name.is_empty():
		display_name = "Blacksmith"
	if npc_id == &"":
		npc_id = &"blacksmith"
	if dialogue == null:
		dialogue = _build_default_dialogue()
	_setup_default_upgrades()
	if not EventBus.blacksmith_upgrade_requested.is_connected(_on_upgrade_requested):
		EventBus.blacksmith_upgrade_requested.connect(_on_upgrade_requested)
	super._ready()


func _exit_tree() -> void:
	if EventBus.blacksmith_upgrade_requested.is_connected(_on_upgrade_requested):
		EventBus.blacksmith_upgrade_requested.disconnect(_on_upgrade_requested)


func _on_upgrade_requested() -> void:
	_request_blacksmith()


func _build_default_dialogue() -> DialogueData:
	var data := DialogueData.new()
	data.speaker_name = "Blacksmith"
	var line_a := DialogueLine.new()
	line_a.text = "The forge is hot. Bring ore, wood, bone, and crystal."
	var line_b := DialogueLine.new()
	line_b.text = "Use the Blacksmith Forge to craft blades. Gold upgrades are available from the forge panel."
	line_b.action = DialogueLine.Action.OPEN_CRAFTING
	line_b.action_payload = &"blacksmith_forge"
	data.lines = [line_a, line_b]
	return data


func _setup_default_upgrades() -> void:
	var rusty: WeaponData = InventoryManager.get_item(&"rusty_sword") as WeaponData
	var iron: WeaponData = InventoryManager.get_item(&"iron_sword") as WeaponData
	if rusty == null:
		rusty = load("res://data/items/rusty_sword.tres") as WeaponData
		if rusty != null:
			InventoryManager.register_item(rusty)
	if iron == null:
		iron = load("res://data/items/iron_sword.tres") as WeaponData
		if iron != null:
			InventoryManager.register_item(iron)
	if rusty != null and iron != null:
		service.register_upgrade(&"rusty_sword", iron, 80)
	var steel: WeaponData = InventoryManager.get_item(&"steel_sword") as WeaponData
	if steel == null:
		steel = load("res://data/items/steel_sword.tres") as WeaponData
		if steel != null:
			InventoryManager.register_item(steel)
	if iron != null and steel != null:
		service.register_upgrade(&"iron_sword", steel, 200)


func _request_blacksmith() -> void:
	EventBus.blacksmith_requested.emit(service)
