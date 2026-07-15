class_name PlayerController
extends CharacterBody3D
## First-person controller with look, move, jump, and melee combat.

const GROUP_NAME: StringName = &"player"

@export var mouse_sensitivity: float = 0.0025
@export var gravity: float = 20.0
@export var jump_velocity: float = 7.0
@export var stats_data: PlayerStatsData

@onready var camera_pivot: Node3D = $CameraPivot
@onready var camera: Camera3D = $CameraPivot/Camera3D
@onready var health: HealthComponent = $HealthComponent
@onready var stats: PlayerStats = $PlayerStats
@onready var combat: PlayerCombat = $PlayerCombat
@onready var hurtbox: HurtboxComponent = $HurtboxComponent
@onready var hitbox: HitboxComponent = $CameraPivot/HitboxComponent
@onready var sword: SwordWeapon = $CameraPivot/SwordWeapon

const FOOTSTEP_INTERVAL: float = 0.38

var _look_yaw: float = 0.0
var _look_pitch: float = 0.0
var _is_alive: bool = true
var _footstep_timer: float = 0.0


func _ready() -> void:
	add_to_group(GROUP_NAME)
	if stats_data != null:
		stats.setup_from_data(stats_data)
		health.set_max_health(stats.max_health, true)
		health.defense = stats.defense
	hurtbox.health = health
	hurtbox.owner_node = self
	combat.hitbox = hitbox
	combat.sword = sword
	_sync_weapon_damage()
	hitbox.set_source(self)
	hitbox.damage = combat.attack_damage
	health.health_changed.connect(_on_health_changed)
	health.died.connect(_on_died)
	hurtbox.hit_received.connect(_on_hit_received)
	stats.leveled_up.connect(_on_leveled_up)
	stats.stats_changed.connect(_on_stats_changed)
	InventoryManager.weapon_equipped.connect(_on_weapon_equipped)
	InventoryManager.equipment_changed.connect(_on_equipment_changed)
	stats.recompute_effective_stats(InventoryManager.get_equipment_bonuses())
	health.set_max_health(stats.max_health, false)
	health.defense = stats.defense
	_sync_weapon_damage()
	EventBus.player_health_changed.emit(health.current_health, health.max_health)
	EventBus.player_spawned.emit(self)


func _unhandled_input(event: InputEvent) -> void:
	if not _is_alive:
		return
	if GameManager.current_state != GameManager.GameState.PLAYING:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion := event as InputEventMouseMotion
		_look_yaw -= motion.relative.x * mouse_sensitivity
		_look_pitch -= motion.relative.y * mouse_sensitivity
		_look_pitch = clampf(_look_pitch, deg_to_rad(-85.0), deg_to_rad(85.0))
		rotation.y = _look_yaw
		camera_pivot.rotation.x = _look_pitch
	if event.is_action_pressed("attack"):
		request_attack()
	if event.is_action_pressed("block"):
		request_block(true)
	elif event.is_action_released("block"):
		request_block(false)
	if event.is_action_pressed("dodge"):
		request_dodge()
	if event.is_action_pressed("interact"):
		request_interact()


func _physics_process(delta: float) -> void:
	if not _is_alive:
		velocity = Vector3.ZERO
		return
	health.is_invulnerable = combat.is_invulnerable()
	if not is_on_floor():
		velocity.y -= gravity * delta
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity
		AudioManager.play_sfx_id(&"player_jump")
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	var speed: float = stats.move_speed
	if combat.is_blocking:
		speed *= 0.5
	if combat.is_dodging:
		speed = combat.dodge_speed
	if direction != Vector3.ZERO:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, speed)
		velocity.z = move_toward(velocity.z, 0.0, speed)
	move_and_slide()
	_update_footsteps(delta)


func _update_footsteps(delta: float) -> void:
	var horizontal_speed: float = Vector2(velocity.x, velocity.z).length()
	var is_stepping: bool = is_on_floor() and horizontal_speed > 0.6 and not combat.is_dodging
	if not is_stepping:
		_footstep_timer = 0.0
		return
	_footstep_timer -= delta
	if _footstep_timer <= 0.0:
		AudioManager.play_sfx_id(&"footstep")
		_footstep_timer = FOOTSTEP_INTERVAL


func request_attack() -> void:
	_sync_weapon_damage()
	combat.try_attack()


func request_block(pressed: bool) -> void:
	combat.set_blocking(pressed)


func request_dodge() -> void:
	combat.try_dodge()


func request_interact() -> void:
	if GameManager.current_state != GameManager.GameState.PLAYING:
		return
	var nearest: InteractableComponent = null
	var nearest_distance: float = INF
	for node in get_tree().get_nodes_in_group("interactable"):
		if node is InteractableComponent:
			var interactable := node as InteractableComponent
			if not interactable.is_enabled:
				continue
			var distance: float = global_position.distance_to(interactable.global_position)
			if distance < nearest_distance and distance <= 2.5:
				nearest = interactable
				nearest_distance = distance
	if nearest != null:
		nearest.interact(self)


func apply_knockback(force: Vector3) -> void:
	velocity.x += force.x
	velocity.z += force.z


func _sync_weapon_damage() -> void:
	combat.attack_damage = maxi(stats.attack, 1)
	if InventoryManager.equipped_weapon != null:
		combat.attack_cooldown = InventoryManager.equipped_weapon.attack_cooldown
	else:
		combat.attack_cooldown = 0.45
	if hitbox != null:
		hitbox.damage = combat.attack_damage


func _on_weapon_equipped(_weapon: WeaponData) -> void:
	_sync_weapon_damage()


func _on_equipment_changed() -> void:
	health.defense = stats.defense
	_sync_weapon_damage()


func _on_hit_received(info: DamageInfo) -> void:
	combat.modify_incoming_damage(info)
	if info.knockback != Vector3.ZERO and info.amount > 0:
		apply_knockback(info.knockback)


func _on_health_changed(current: int, maximum: int) -> void:
	EventBus.player_health_changed.emit(current, maximum)


func _on_died() -> void:
	_is_alive = false
	combat.set_blocking(false)
	if hitbox != null:
		hitbox.disable()
	velocity = Vector3.ZERO
	EventBus.player_died.emit()
	GameManager.current_state = GameManager.GameState.GAME_OVER
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func respawn_at(world_position: Vector3, health_ratio: float = 0.5) -> void:
	_is_alive = true
	combat.set_blocking(false)
	if hitbox != null:
		hitbox.disable()
	velocity = Vector3.ZERO
	global_position = world_position
	var revive_hp: int = maxi(1, int(round(float(health.max_health) * clampf(health_ratio, 0.05, 1.0))))
	health.revive(revive_hp)
	health.defense = stats.defense
	_sync_weapon_damage()
	EventBus.player_health_changed.emit(health.current_health, health.max_health)


func _on_leveled_up(_new_level: int) -> void:
	health.set_max_health(stats.max_health, false)
	health.defense = stats.defense
	_sync_weapon_damage()


func _on_stats_changed() -> void:
	health.defense = stats.defense
	_sync_weapon_damage()


func write_to_save_data(data: SaveData) -> void:
	data.player_position = global_position
	data.player_rotation_y = rotation.y
	data.health = health.current_health
	stats.write_to_save_data(data)


func apply_save_data(data: SaveData) -> void:
	stats.apply_save_data(data)
	health.set_max_health(stats.max_health, false)
	health.defense = stats.defense
	health.is_dead = false
	_is_alive = true
	health.current_health = clampi(data.health, 1, health.max_health)
	health.health_changed.emit(health.current_health, health.max_health)
	global_position = data.player_position
	_look_yaw = data.player_rotation_y
	rotation.y = _look_yaw
	velocity = Vector3.ZERO
	_sync_weapon_damage()
	EventBus.player_health_changed.emit(health.current_health, health.max_health)
