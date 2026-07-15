class_name EventMerchantNpc
extends MerchantNpc
## Temporary traveling merchant spawned by world events.


func _ready() -> void:
	display_name = "Traveling Merchant"
	npc_id = &"traveling_merchant"
	if shop_data == null:
		shop_data = load("res://data/shops/traveling_merchant.tres") as ShopData
	dialogue = _build_travel_dialogue()
	super._ready()


func _build_travel_dialogue() -> DialogueData:
	var data := DialogueData.new()
	data.speaker_name = "Traveling Merchant"
	var line_a := DialogueLine.new()
	line_a.text = "Roads are rough lately. Lucky you found me before the wolves did."
	var line_b := DialogueLine.new()
	line_b.text = "Browse what I hauled from the outer markets."
	line_b.action = DialogueLine.Action.OPEN_SHOP
	data.lines = [line_a, line_b]
	return data
