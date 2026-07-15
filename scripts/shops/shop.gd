class_name Shop
extends RefCounted
## Runtime shop that buys and sells through InventoryManager.

signal purchase_succeeded(item: ItemData)
signal purchase_failed(reason: String)
signal sale_succeeded(item: ItemData, gold: int)

var shop_data: ShopData


func _init(data: ShopData = null) -> void:
	shop_data = data


func buy(offer_index: int) -> bool:
	if shop_data == null or offer_index < 0 or offer_index >= shop_data.offers.size():
		purchase_failed.emit("Invalid offer")
		return false
	var offer: ShopOfferData = shop_data.offers[offer_index]
	if offer.item == null:
		purchase_failed.emit("Missing item")
		return false
	if offer.stock == 0:
		purchase_failed.emit("Out of stock")
		return false
	var price: int = offer.get_price()
	if not InventoryManager.spend_gold(price):
		purchase_failed.emit("Not enough gold")
		return false
	var leftover: int = InventoryManager.add_item(offer.item, 1)
	if leftover > 0:
		InventoryManager.add_gold(price)
		purchase_failed.emit("Inventory full")
		return false
	if offer.stock > 0:
		offer.stock -= 1
	purchase_succeeded.emit(offer.item)
	return true


func sell(item_id: StringName, quantity: int = 1) -> bool:
	if shop_data == null or not shop_data.buys_from_player:
		purchase_failed.emit("Shop does not buy items")
		return false
	if not InventoryManager.has_item(item_id, quantity):
		purchase_failed.emit("Item not in inventory")
		return false
	var item: ItemData = InventoryManager.get_item(item_id)
	if item == null:
		purchase_failed.emit("Unknown item")
		return false
	var gold_gain: int = int(round(float(item.sell_value) * shop_data.buy_price_multiplier * float(quantity)))
	InventoryManager.remove_item(item_id, quantity)
	InventoryManager.add_gold(gold_gain)
	sale_succeeded.emit(item, gold_gain)
	return true
