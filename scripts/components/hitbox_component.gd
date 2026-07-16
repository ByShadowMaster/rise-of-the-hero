class_name HitboxComponent
extends Area3D
## Deals damage to HurtboxComponent nodes via area overlap and shape queries.

signal hit_landed(hurtbox: HurtboxComponent, info: DamageInfo)

@export var damage: int = 1
@export var knockback_force: float = 4.0
@export var active: bool = false

var _source: Node = null
var _hit_targets: Array[HurtboxComponent] = []
var _shape_node: CollisionShape3D


func _ready() -> void:
	monitoring = false
	monitorable = false
	collision_layer = 0
	_shape_node = get_node_or_null("CollisionShape3D") as CollisionShape3D
	area_entered.connect(_on_area_entered)


func _physics_process(_delta: float) -> void:
	if active:
		_query_hits()


func set_source(source: Node) -> void:
	_source = source


func enable() -> void:
	active = true
	_hit_targets.clear()
	monitoring = true
	_query_hits()
	call_deferred("_query_hits")


func disable() -> void:
	active = false
	monitoring = false
	_hit_targets.clear()


func _on_area_entered(area: Area3D) -> void:
	_try_hit(area)


func _query_hits() -> void:
	if not active or _shape_node == null or _shape_node.shape == null:
		return
	var world := get_world_3d()
	if world == null:
		return
	var space := world.direct_space_state
	if space == null:
		return
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = _shape_node.shape
	params.transform = _shape_node.global_transform
	params.collision_mask = collision_mask
	params.collide_with_areas = true
	params.collide_with_bodies = false
	var exclude: Array[RID] = []
	if _source is CollisionObject3D:
		exclude.append((_source as CollisionObject3D).get_rid())
	params.exclude = exclude
	var results: Array[Dictionary] = space.intersect_shape(params, 32)
	for result in results:
		var collider: Variant = result.get("collider")
		if collider is Area3D:
			_try_hit(collider as Area3D)


func _try_hit(area: Area3D) -> void:
	if not active:
		return
	if not area is HurtboxComponent:
		return
	var hurtbox := area as HurtboxComponent
	if hurtbox in _hit_targets:
		return
	if hurtbox.get_owner_node() == _source:
		return
	_hit_targets.append(hurtbox)
	var info := DamageInfo.create(damage, _source)
	info.hit_position = global_position
	# Presentation-only crit flag (does not change damage amount).
	if _source != null and _source.is_in_group("player") and randf() < 0.12:
		info.is_critical = true
	if knockback_force > 0.0 and _source is Node3D:
		var source_3d := _source as Node3D
		var push: Vector3 = hurtbox.global_position - source_3d.global_position
		push.y = 0.0
		if push.length_squared() > 0.001:
			info.knockback = push.normalized() * knockback_force
	hurtbox.receive_hit(info)
	hit_landed.emit(hurtbox, info)
	EventBus.damage_dealt.emit(hurtbox.get_owner_node(), info)
