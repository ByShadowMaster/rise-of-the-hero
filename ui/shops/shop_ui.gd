extends CanvasLayer
## Two-column merchant UI: sell list and buy list.

@onready var frame: PanelFrame = %PanelFrame
@onready var sell_list: ItemList = %SellList
@onready var buy_list: ItemList = %BuyList
@onready var details_label: Label = %DetailsLabel
@onready var buy_button: Button = %BuyButton
@onready var sell_button: Button = %SellButton
@onready var status_label: Label = %StatusLabel

var _shop: Shop
var _shop_data: ShopData
var _sellable_ids: Array[StringName] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	frame.set_frame_visible(false)
	frame.close_requested.connect(close)
	UiStyle.apply_button(buy_button)
	UiStyle.apply_button(sell_button)
	details_label.add_theme_color_override("font_color", UiStyle.body_color())
	status_label.add_theme_color_override("font_color", UiStyle.muted_color())
	buy_button.pressed.connect(_on_buy_pressed)
	sell_button.pressed.connect(_on_sell_pressed)
	buy_list.item_selected.connect(_on_buy_selected)
	sell_list.item_selected.connect(_on_sell_selected)
	EventBus.shop_requested.connect(open_with_data)


func _unhandled_input(event: InputEvent) -> void:
	if not frame.visible:
		return
	if event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func open_with_data(shop_data: ShopData) -> void:
	_shop_data = shop_data
	_shop = Shop.new(shop_data)
	_shop.purchase_succeeded.connect(_on_purchase_succeeded)
	_shop.purchase_failed.connect(_on_shop_failed)
	_shop.sale_succeeded.connect(_on_sale_succeeded)
	frame.set_title(shop_data.shop_name if shop_data else "Merchant")
	frame.set_frame_visible(true)
	frame.set_gold(InventoryManager.gold)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	GameManager.current_state = GameManager.GameState.DIALOGUE
	status_label.text = "Select an item to buy or sell."
	_refresh()


func close() -> void:
	frame.set_frame_visible(false)
	_shop = null
	_shop_data = null
	if GameManager.current_state == GameManager.GameState.DIALOGUE:
		GameManager.current_state = GameManager.GameState.PLAYING
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _refresh() -> void:
	frame.set_gold(InventoryManager.gold)
	buy_list.clear()
	sell_list.clear()
	_sellable_ids.clear()
	if _shop_data == null:
		return
	for offer in _shop_data.offers:
		if offer.item == null:
			continue
		var stock_text := "∞" if offer.stock < 0 else str(offer.stock)
		var affordable := InventoryManager.gold >= offer.get_price()
		var mark := "" if affordable else " (need gold)"
		buy_list.add_item("%s — %dg [%s]%s" % [offer.item.display_name, offer.get_price(), stock_text, mark])
	if _shop_data.buys_from_player:
		for slot in InventoryManager.inventory.slots:
			if slot.is_empty() or slot.item == null:
				continue
			if slot.item.sell_value <= 0:
				continue
			_sellable_ids.append(slot.item.id)
			sell_list.add_item("%s x%d — +%dg" % [slot.item.display_name, slot.quantity, slot.item.sell_value])


func _on_buy_selected(index: int) -> void:
	if _shop_data == null or index < 0 or index >= _shop_data.offers.size():
		return
	var offer: ShopOfferData = _shop_data.offers[index]
	if offer.item == null:
		return
	details_label.text = "%s\n%s\nPrice: %dg" % [offer.item.display_name, offer.item.description, offer.get_price()]
	buy_button.disabled = InventoryManager.gold < offer.get_price()


func _on_sell_selected(index: int) -> void:
	if index < 0 or index >= _sellable_ids.size():
		return
	var item: ItemData = InventoryManager.get_item(_sellable_ids[index])
	if item == null:
		return
	details_label.text = "%s\nSell for %dg each." % [item.display_name, item.sell_value]
	sell_button.disabled = false


func _on_buy_pressed() -> void:
	if _shop == null:
		return
	var selected: PackedInt32Array = buy_list.get_selected_items()
	if selected.is_empty():
		status_label.text = "Select an item to buy."
		return
	_shop.buy(selected[0])
	_refresh()


func _on_sell_pressed() -> void:
	if _shop == null or _shop_data == null or not _shop_data.buys_from_player:
		status_label.text = "This shop does not buy items."
		return
	var selected: PackedInt32Array = sell_list.get_selected_items()
	if selected.is_empty():
		status_label.text = "Select an item to sell."
		return
	var item_id: StringName = _sellable_ids[selected[0]]
	_shop.sell(item_id, 1)
	_refresh()


func _on_purchase_succeeded(item: ItemData) -> void:
	status_label.text = "Bought %s." % item.display_name
	frame.set_gold(InventoryManager.gold)
	AudioManager.play_sfx_id(&"merchant_coin")


func _on_sale_succeeded(item: ItemData, gold_amount: int) -> void:
	status_label.text = "Sold %s for %dg." % [item.display_name, gold_amount]
	frame.set_gold(InventoryManager.gold)
	AudioManager.play_sfx_id(&"merchant_coin")


func _on_shop_failed(reason: String) -> void:
	status_label.text = reason
