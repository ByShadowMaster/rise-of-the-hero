extends Node3D
## Spawns find-quest item pickups in the open world.

const PICKUP_SCENE := preload("res://scenes/items/item_pickup.tscn")

## item_id -> world position
const SPAWNS: Dictionary = {
	&"farmers_rake": Vector3(-18, 2.3, 28),
	&"lost_locket": Vector3(18, 2.3, 36),
	&"merchants_ledger": Vector3(8, 2.3, 62),
	&"hunters_map": Vector3(-40, 3.2, -100),
	&"stolen_relic": Vector3(45, 3.2, -90),
	&"scholars_tome": Vector3(150, 9.2, -100),
	&"royal_signet": Vector3(160, 9.2, -80),
	&"corrupted_amulet": Vector3(20, 4.5, -340),
	&"swamp_charm": Vector3(-155, 3.5, -210),
	&"village_heirloom": Vector3(-8, 2.3, 48),
	&"ancient_key_fragment": Vector3(12, 5.0, -430),
}


func _ready() -> void:
	for item_id in SPAWNS.keys():
		_spawn_pickup(item_id, SPAWNS[item_id])


func _spawn_pickup(item_id: StringName, position_3d: Vector3) -> void:
	var item: ItemData = InventoryManager.get_item(item_id)
	if item == null:
		var path := "res://data/items/%s.tres" % String(item_id)
		if ResourceLoader.exists(path):
			item = load(path) as ItemData
			if item != null:
				InventoryManager.register_item(item)
	if item == null:
		push_warning("Quest pickup missing item: %s" % String(item_id))
		return
	var pickup: ItemPickup = PICKUP_SCENE.instantiate() as ItemPickup
	pickup.name = "Pickup_%s" % String(item_id)
	pickup.setup(item, 1, 0)
	add_child(pickup)
	pickup.global_position = position_3d
