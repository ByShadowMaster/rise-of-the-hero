class_name ShopData
extends Resource
## Merchant inventory definition.

@export var id: StringName = &""
@export var shop_name: String = ""
@export var offers: Array[ShopOfferData] = []
@export var buys_from_player: bool = true
@export var buy_price_multiplier: float = 0.5
