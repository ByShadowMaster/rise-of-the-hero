class_name ItemPickup
extends Area3D
## World pickup for items or gold. Walk over to collect.

@export var item: ItemData
@export var quantity: int = 1
@export var gold_amount: int = 0
@export var bob_speed: float = 2.0
@export var bob_height: float = 0.15

@onready var mesh_instance: MeshInstance3D = $MeshInstance3D
@onready var label: Label3D = $Label3D

var _base_y: float = 0.0
var _time: float = 0.0
var _collected: bool = false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	monitorable = false
	body_entered.connect(_on_body_entered)
	_base_y = position.y
	_apply_visuals()


func setup(p_item: ItemData = null, p_quantity: int = 1, p_gold: int = 0) -> void:
	item = p_item
	quantity = p_quantity
	gold_amount = p_gold
	if is_inside_tree():
		_apply_visuals()


func _process(delta: float) -> void:
	_time += delta
	position.y = _base_y + sin(_time * bob_speed) * bob_height
	rotate_y(delta * 1.5)


func _apply_visuals() -> void:
	if mesh_instance == null:
		return
	var mat := StandardMaterial3D.new()
	mat.roughness = 0.45
	if gold_amount > 0 and item == null:
		mat.albedo_color = Color(0.95, 0.8, 0.2)
		if label:
			label.text = "+%dg" % gold_amount
	elif item != null:
		var rarity_col := ItemData.get_rarity_color(item)
		match item.item_type:
			ItemData.ItemType.WEAPON, ItemData.ItemType.RELIC:
				mat.albedo_color = rarity_col
			ItemData.ItemType.POTION:
				mat.albedo_color = Color(0.85, 0.25, 0.3)
			ItemData.ItemType.QUEST:
				mat.albedo_color = Color(0.55, 0.35, 0.85)
			ItemData.ItemType.MATERIAL:
				mat.albedo_color = rarity_col.lerp(Color(0.45, 0.55, 0.4), 0.35)
			_:
				mat.albedo_color = rarity_col
		if label:
			var qty := "" if quantity <= 1 else " x%d" % quantity
			label.text = "%s%s" % [item.display_name, qty]
			label.modulate = rarity_col
	else:
		mat.albedo_color = Color(0.6, 0.6, 0.6)
		if label:
			label.text = "Item"
	mesh_instance.material_override = mat


func _on_body_entered(body: Node3D) -> void:
	if _collected or not body.is_in_group("player"):
		return
	_collected = true
	if gold_amount > 0:
		InventoryManager.add_gold(gold_amount)
		EventBus.notice.emit("Picked up %d gold" % gold_amount)
	if item != null and quantity > 0:
		var leftover: int = InventoryManager.add_item(item, quantity)
		var taken: int = quantity - leftover
		if taken > 0:
			EventBus.item_picked_up.emit(item, taken)
		if leftover > 0:
			_collected = false
			quantity = leftover
			_apply_visuals()
			return
	queue_free()
