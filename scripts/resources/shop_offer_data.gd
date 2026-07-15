class_name ShopOfferData
extends Resource
## Single merchant shop offer.

@export var item: ItemData
@export var stock: int = -1
@export var price_override: int = -1


func get_price() -> int:
	if price_override >= 0:
		return price_override
	if item == null:
		return 0
	return item.buy_value
