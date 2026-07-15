class_name MerchantNpc
extends NpcBase
## Merchant — dialogue then opens the shop.

@export var shop_data: ShopData


func _ready() -> void:
	if display_name.is_empty():
		display_name = "Merchant"
	if npc_id == &"":
		npc_id = &"merchant"
	if dialogue == null:
		dialogue = _build_default_dialogue()
	super._ready()


func _build_default_dialogue() -> DialogueData:
	var data := DialogueData.new()
	data.speaker_name = "Merchant"
	var line_a := DialogueLine.new()
	line_a.text = "Welcome! Blades, potions, and supplies — if you have the coin."
	var line_b := DialogueLine.new()
	line_b.text = "Take a look at my wares."
	line_b.action = DialogueLine.Action.OPEN_SHOP
	data.lines = [line_a, line_b]
	return data


func _request_shop() -> void:
	if shop_data != null:
		EventBus.shop_requested.emit(shop_data)
