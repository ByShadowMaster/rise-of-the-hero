extends CanvasLayer
## Blacksmith upgrade panel.

@onready var panel: Control = %Panel
@onready var status_label: Label = %StatusLabel
@onready var upgrade_button: Button = %UpgradeButton
@onready var close_button: Button = %CloseButton

var _service: BlacksmithService


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	panel.visible = false
	upgrade_button.pressed.connect(_on_upgrade_pressed)
	close_button.pressed.connect(close)
	EventBus.blacksmith_requested.connect(open_with_service)


func open_with_service(service: BlacksmithService) -> void:
	_service = service
	if _service != null:
		if not _service.upgrade_succeeded.is_connected(_on_upgrade_succeeded):
			_service.upgrade_succeeded.connect(_on_upgrade_succeeded)
		if not _service.upgrade_failed.is_connected(_on_upgrade_failed):
			_service.upgrade_failed.connect(_on_upgrade_failed)
	panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	GameManager.current_state = GameManager.GameState.DIALOGUE
	_refresh_status()


func close() -> void:
	panel.visible = false
	_service = null
	if GameManager.current_state == GameManager.GameState.DIALOGUE:
		GameManager.current_state = GameManager.GameState.PLAYING
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _refresh_status() -> void:
	var equipped := InventoryManager.equipped_weapon
	var owned_rusty := InventoryManager.has_item(&"rusty_sword")
	var owned_iron := InventoryManager.has_item(&"iron_sword")
	var weapon_name := "None"
	if equipped != null:
		weapon_name = equipped.display_name
	elif owned_iron:
		weapon_name = "Iron Sword (owned)"
	elif owned_rusty:
		weapon_name = "Rusty Sword (owned)"
	status_label.text = "Weapon: %s\nUpgrade: Rusty → Iron (50g)\nGold: %d" % [weapon_name, InventoryManager.gold]


func _on_upgrade_pressed() -> void:
	if _service == null:
		return
	var weapon_id := &"rusty_sword"
	if InventoryManager.equipped_weapon != null:
		weapon_id = InventoryManager.equipped_weapon.id
	elif not InventoryManager.has_item(&"rusty_sword"):
		# Ensure starter sword exists for graybox flow.
		var rusty := InventoryManager.get_item(&"rusty_sword")
		if rusty == null:
			rusty = load("res://data/items/rusty_sword.tres") as ItemData
			if rusty != null:
				InventoryManager.register_item(rusty)
		if rusty != null:
			InventoryManager.add_item(rusty, 1)
			if rusty is WeaponData:
				InventoryManager.equip_weapon(rusty as WeaponData)
	_service.upgrade(weapon_id)
	_refresh_status()


func _on_upgrade_succeeded(weapon: WeaponData, cost: int) -> void:
	status_label.text = "Upgraded to %s for %dg!\nGold: %d" % [weapon.display_name, cost, InventoryManager.gold]


func _on_upgrade_failed(reason: String) -> void:
	status_label.text = reason + "\nGold: %d" % InventoryManager.gold
	_refresh_status()
