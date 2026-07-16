class_name EnemyBase
extends CharacterBody3D
## Basic enemy with chase/attack AI, damage feedback, and death.

signal died(enemy_id: StringName)

@export var enemy_data: EnemyData
@export var gravity: float = 20.0
@export var attack_active_duration: float = 0.25

@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: HurtboxComponent = $HurtboxComponent
@onready var hitbox: HitboxComponent = $HitboxComponent
@onready var state_machine: EnemyAIStateMachine = $AIStateMachine
@onready var loot_drop: LootDropComponent = $LootDropComponent
@onready var mesh_instance: MeshInstance3D = $MeshInstance3D
@onready var health_bar: WorldHealthBar = $WorldHealthBar

var home_position: Vector3 = Vector3.ZERO
var player_target: Node3D = null
var _attack_cooldown_left: float = 0.0
var _attack_active_left: float = 0.0
var _patrol_index: int = 0
var _base_color: Color = Color(0.35, 0.75, 0.35)
var _flash_tween: Tween
var _aggro_sound_played: bool = false


func _ready() -> void:
	home_position = global_position
	add_to_group("enemy")
	hurtbox.health = health
	hurtbox.owner_node = self
	hitbox.set_source(self)
	hitbox.disable()
	if enemy_data != null:
		_apply_data(enemy_data)
	else:
		_update_visual_tint()
		if health_bar != null:
			health_bar.setup(health.max_health, health.current_health)
	health.health_changed.connect(_on_health_changed)
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	hurtbox.hit_received.connect(_on_hit_received)
	EventBus.player_spawned.connect(_on_player_spawned)
	_find_player()


func _physics_process(delta: float) -> void:
	if health.is_dead:
		return
	if not is_on_floor():
		velocity.y -= gravity * delta
	if _attack_cooldown_left > 0.0:
		_attack_cooldown_left = maxf(0.0, _attack_cooldown_left - delta)
	if _attack_active_left > 0.0:
		_attack_active_left = maxf(0.0, _attack_active_left - delta)
		if _attack_active_left <= 0.0:
			hitbox.disable()
	move_and_slide()


func _apply_data(data: EnemyData) -> void:
	if data.id != &"":
		name = String(data.id)
	health.set_max_health(data.max_health, true)
	health.defense = data.defense
	hitbox.damage = data.attack_damage
	loot_drop.loot_table = data.loot_table
	_update_visual_tint()
	if health_bar != null:
		health_bar.setup(data.max_health, data.max_health)


func _update_visual_tint() -> void:
	if mesh_instance == null:
		return
	if enemy_data != null:
		match String(enemy_data.id):
			"wolf":
				_base_color = Color(0.45, 0.42, 0.40)
			"forest_guardian":
				_base_color = Color(0.55, 0.22, 0.22)
			_:
				_base_color = Color(0.35, 0.75, 0.35)
	var material := StandardMaterial3D.new()
	material.albedo_color = _base_color
	material.roughness = 0.7
	mesh_instance.material_override = material


func is_action_locked() -> bool:
	return false


func can_detect_player() -> bool:
	if player_target == null or enemy_data == null:
		return false
	if not is_instance_valid(player_target):
		return false
	return global_position.distance_to(player_target.global_position) <= enemy_data.detection_range


func has_player_target() -> bool:
	return player_target != null and is_instance_valid(player_target)


func is_player_in_attack_range() -> bool:
	if not has_player_target() or enemy_data == null:
		return false
	return global_position.distance_to(player_target.global_position) <= enemy_data.attack_range


func is_attack_ready() -> bool:
	return _attack_cooldown_left <= 0.0


func notify_aggro() -> void:
	if _aggro_sound_played or health.is_dead:
		return
	_aggro_sound_played = true
	AudioManager.play_enemy_aggro()


func clear_aggro() -> void:
	_aggro_sound_played = false


func perform_attack() -> void:
	if enemy_data == null or health.is_dead:
		return
	_attack_cooldown_left = enemy_data.attack_cooldown
	_attack_active_left = attack_active_duration
	face_player()
	hitbox.damage = enemy_data.attack_damage
	hitbox.enable()
	AudioManager.play_enemy_attack()


func begin_patrol() -> void:
	_patrol_index = 0


func patrol(_delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0


func chase_player(_delta: float) -> void:
	if not has_player_target() or enemy_data == null:
		velocity.x = 0.0
		velocity.z = 0.0
		return
	face_player()
	var direction: Vector3 = player_target.global_position - global_position
	direction.y = 0.0
	if direction.length_squared() < 0.001:
		velocity.x = 0.0
		velocity.z = 0.0
		return
	direction = direction.normalized()
	velocity.x = direction.x * enemy_data.move_speed
	velocity.z = direction.z * enemy_data.move_speed


func return_home(_delta: float) -> void:
	if enemy_data == null:
		return
	var direction: Vector3 = home_position - global_position
	direction.y = 0.0
	if direction.length() < 0.5:
		velocity.x = 0.0
		velocity.z = 0.0
		return
	direction = direction.normalized()
	look_at(global_position + direction, Vector3.UP)
	velocity.x = direction.x * enemy_data.move_speed
	velocity.z = direction.z * enemy_data.move_speed


func has_returned_home() -> bool:
	return global_position.distance_to(home_position) <= 0.75


func face_player() -> void:
	if not has_player_target():
		return
	var direction: Vector3 = player_target.global_position - global_position
	direction.y = 0.0
	if direction.length_squared() < 0.001:
		return
	look_at(global_position + direction.normalized(), Vector3.UP)


func apply_knockback(force: Vector3) -> void:
	velocity.x += force.x
	velocity.z += force.z


func _find_player() -> void:
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	for node in players:
		if node is Node3D and is_instance_valid(node):
			player_target = node as Node3D
			return


func _on_player_spawned(player: Node) -> void:
	if player is Node3D:
		player_target = player as Node3D


func _on_hit_received(info: DamageInfo) -> void:
	if info != null and info.knockback != Vector3.ZERO and info.amount > 0:
		apply_knockback(info.knockback)


func _on_health_changed(current: int, maximum: int) -> void:
	if health_bar != null:
		health_bar.set_health(current, maximum)


func _on_damaged(info: DamageInfo) -> void:
	if info == null or info.amount <= 0:
		return
	_flash_hit()


func _flash_hit() -> void:
	if mesh_instance == null:
		return
	var material := mesh_instance.material_override as StandardMaterial3D
	if material == null:
		return
	if _flash_tween != null:
		_flash_tween.kill()
	material.albedo_color = Color(1.0, 0.2, 0.2)
	_flash_tween = create_tween()
	_flash_tween.tween_property(material, "albedo_color", _base_color, 0.15)


func _on_died() -> void:
	hitbox.disable()
	hurtbox.set_deferred("monitorable", false)
	if health_bar != null:
		health_bar.visible = false
	if state_machine != null:
		state_machine.set_process(false)
		state_machine.set_physics_process(false)
	velocity = Vector3.ZERO
	var enemy_id: StringName = enemy_data.id if enemy_data else &""
	if loot_drop != null:
		loot_drop.drop_loot(global_position, {"is_boss": self is BossBase, "luck": 0.0})
	died.emit(enemy_id)
	EventBus.enemy_died.emit(self, enemy_id)
	# Presentation hook: prefer BossVisual, then EnemyVisual.
	var visual := get_node_or_null("BossVisual")
	if visual == null:
		visual = get_node_or_null("EnemyVisual")
	if visual != null and visual.has_method("play_death"):
		visual.call("play_death")
		return
	var death_tween := create_tween()
	death_tween.tween_property(self, "scale", Vector3(0.05, 0.05, 0.05), 0.25)
	death_tween.tween_callback(queue_free)
