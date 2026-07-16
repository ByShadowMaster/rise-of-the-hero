class_name BossBase
extends EnemyBase
## Reusable boss framework: attack patterns, phases, HUD bar, death rewards.

signal phase_changed(phase: int)
signal attack_started(attack_id: StringName)
signal attack_finished(attack_id: StringName)

@export var boss_data: BossData

var current_phase: int = 1
var available_attacks: PackedStringArray = PackedStringArray()

var _action_locked: bool = false
var _charge_active: bool = false
var _charge_dir: Vector3 = Vector3.ZERO
var _charge_speed: float = 14.0
var _charge_time_left: float = 0.0
var _windup_left: float = 0.0
var _pending_attack: BossAttackData = null
var _attack_by_id: Dictionary = {}
var _cooldown_scale: float = 1.0
var _phase_notified: int = 1


func _ready() -> void:
	if boss_data != null:
		enemy_data = boss_data
		available_attacks = boss_data.attack_ids
		_build_attack_lookup()
	super._ready()
	add_to_group("boss")
	if health_bar != null and (boss_data == null or not boss_data.show_world_health_bar):
		health_bar.visible = false
	var boss_id: StringName = boss_data.id if boss_data else &""
	EventBus.boss_encounter_started.emit(boss_id)
	_emit_boss_health()
	if not health.health_changed.is_connected(_on_boss_health_changed):
		health.health_changed.connect(_on_boss_health_changed)


func _physics_process(delta: float) -> void:
	if health.is_dead:
		return
	if _windup_left > 0.0:
		_windup_left = maxf(0.0, _windup_left - delta)
		velocity.x = 0.0
		velocity.z = 0.0
		if _windup_left <= 0.0 and _pending_attack != null:
			_execute_resolved_attack(_pending_attack)
		super._physics_process(delta)
		return
	if _charge_active:
		_update_charge(delta)
		super._physics_process(delta)
		return
	super._physics_process(delta)


func is_action_locked() -> bool:
	return _action_locked or _charge_active or _windup_left > 0.0


func is_player_in_attack_range() -> bool:
	if not has_player_target() or boss_data == null:
		return super.is_player_in_attack_range()
	var distance: float = global_position.distance_to(player_target.global_position)
	return distance <= boss_data.engage_range


func perform_attack() -> void:
	if boss_data == null or health.is_dead or is_action_locked():
		return
	var attack := _select_attack()
	if attack == null:
		_perform_basic_melee()
		return
	attack_started.emit(attack.id)
	_action_locked = true
	_attack_cooldown_left = maxf(attack.cooldown, boss_data.attack_cooldown) * _cooldown_scale
	face_player()
	if attack.windup_duration > 0.0:
		_pending_attack = attack
		_windup_left = attack.windup_duration
		velocity = Vector3.ZERO
		_telegraph(attack)
		return
	_execute_resolved_attack(attack)


func execute_boss_attack(attack_id: StringName) -> void:
	var attack: BossAttackData = _attack_by_id.get(attack_id) as BossAttackData
	if attack == null:
		_perform_basic_melee()
		return
	attack_started.emit(attack.id)
	_action_locked = true
	_attack_cooldown_left = maxf(attack.cooldown, boss_data.attack_cooldown if boss_data else 1.0) * _cooldown_scale
	face_player()
	_execute_resolved_attack(attack)


func set_phase(phase: int) -> void:
	if phase == current_phase:
		return
	current_phase = phase
	phase_changed.emit(current_phase)
	if boss_data != null:
		EventBus.boss_phase_changed.emit(boss_data.id, current_phase)
	if current_phase >= 3:
		_cooldown_scale = 0.7
	elif current_phase >= 2:
		_cooldown_scale = 0.85
	else:
		_cooldown_scale = 1.0
	if current_phase > _phase_notified and boss_data != null:
		_phase_notified = current_phase
		EventBus.notice.emit("%s grows more aggressive!" % boss_data.display_name)


func _build_attack_lookup() -> void:
	_attack_by_id.clear()
	if boss_data == null:
		return
	for attack in boss_data.attacks:
		if attack == null or attack.id == &"":
			continue
		_attack_by_id[attack.id] = attack


func _select_attack() -> BossAttackData:
	if boss_data == null:
		return null
	if not has_player_target():
		return null
	var distance: float = global_position.distance_to(player_target.global_position)
	var candidates: Array[BossAttackData] = []
	var total_weight: float = 0.0
	for attack in boss_data.attacks:
		if attack == null:
			continue
		if distance < attack.range_min or distance > attack.range_max:
			continue
		candidates.append(attack)
		total_weight += maxf(0.01, attack.weight)
	if candidates.is_empty():
		# Prefer melee definitions if any, else null for basic fallback.
		for attack in boss_data.attacks:
			if attack != null and attack.attack_type == BossAttackData.AttackType.MELEE:
				return attack
		return null
	var roll: float = randf() * total_weight
	var cursor: float = 0.0
	for attack in candidates:
		cursor += maxf(0.01, attack.weight)
		if roll <= cursor:
			return attack
	return candidates.back()


func _execute_resolved_attack(attack: BossAttackData) -> void:
	_pending_attack = null
	match attack.attack_type:
		BossAttackData.AttackType.CHARGE:
			_start_charge(attack)
		_:
			_start_melee(attack)


func _perform_basic_melee() -> void:
	_attack_cooldown_left = enemy_data.attack_cooldown if enemy_data else 1.0
	_attack_active_left = attack_active_duration
	face_player()
	hitbox.damage = enemy_data.attack_damage if enemy_data else 5
	hitbox.knockback_force = 7.0
	hitbox.enable()
	AudioManager.play_enemy_attack()
	_action_locked = false


func _start_melee(attack: BossAttackData) -> void:
	_attack_active_left = attack.active_duration
	face_player()
	hitbox.damage = attack.damage
	hitbox.knockback_force = attack.knockback
	hitbox.enable()
	AudioManager.play_enemy_attack()
	_flash_attack_color(Color(0.85, 0.45, 0.15))
	_finish_action_after(attack.active_duration, attack.id)


func _start_charge(attack: BossAttackData) -> void:
	face_player()
	_charge_dir = Vector3.ZERO
	if has_player_target():
		_charge_dir = player_target.global_position - global_position
		_charge_dir.y = 0.0
		if _charge_dir.length_squared() > 0.001:
			_charge_dir = _charge_dir.normalized()
	_charge_speed = attack.charge_speed
	_charge_time_left = attack.charge_duration
	_charge_active = true
	_attack_active_left = attack.charge_duration
	hitbox.damage = attack.damage
	hitbox.knockback_force = attack.knockback
	hitbox.enable()
	AudioManager.play_enemy_attack()
	_flash_attack_color(Color(0.95, 0.2, 0.15))


func _update_charge(delta: float) -> void:
	_charge_time_left = maxf(0.0, _charge_time_left - delta)
	if _charge_dir.length_squared() > 0.001:
		velocity.x = _charge_dir.x * _charge_speed
		velocity.z = _charge_dir.z * _charge_speed
	else:
		velocity.x = 0.0
		velocity.z = 0.0
	if _charge_time_left <= 0.0:
		_end_charge()


func _end_charge() -> void:
	_charge_active = false
	_attack_active_left = 0.0
	hitbox.disable()
	velocity.x = 0.0
	velocity.z = 0.0
	_action_locked = false
	attack_finished.emit(&"charge")


func _telegraph(attack: BossAttackData) -> void:
	if attack.attack_type == BossAttackData.AttackType.CHARGE:
		_flash_attack_color(Color(1.0, 0.85, 0.2))
	else:
		_flash_attack_color(Color(0.7, 0.55, 0.2))


func _flash_attack_color(color: Color) -> void:
	if mesh_instance == null:
		return
	var material := mesh_instance.material_override as StandardMaterial3D
	if material == null:
		return
	if _flash_tween != null:
		_flash_tween.kill()
	material.albedo_color = color
	_flash_tween = create_tween()
	_flash_tween.tween_property(material, "albedo_color", _base_color, 0.35)


func _finish_action_after(duration: float, attack_id: StringName) -> void:
	var timer := get_tree().create_timer(maxf(0.05, duration))
	timer.timeout.connect(func() -> void:
		if not is_instance_valid(self) or health.is_dead:
			return
		_action_locked = false
		attack_finished.emit(attack_id)
	)


func _emit_boss_health() -> void:
	var title: String = boss_data.boss_health_bar_title if boss_data else name
	EventBus.boss_health_changed.emit(health.current_health, health.max_health, title)


func _on_boss_health_changed(current: int, maximum: int) -> void:
	var title: String = boss_data.boss_health_bar_title if boss_data else name
	EventBus.boss_health_changed.emit(current, maximum, title)
	_update_phase_from_health(current, maximum)


func _update_phase_from_health(current: int, maximum: int) -> void:
	if boss_data == null or maximum <= 0:
		return
	var ratio: float = float(current) / float(maximum)
	var thresholds: PackedFloat32Array = boss_data.phase_health_thresholds
	var phase: int = 1
	for threshold in thresholds:
		if ratio <= threshold:
			phase += 1
	set_phase(phase)


func _on_died() -> void:
	_charge_active = false
	_action_locked = false
	_windup_left = 0.0
	var boss_id: StringName = boss_data.id if boss_data else &""
	_grant_death_rewards()
	GameManager.register_boss_defeated(boss_id)
	super._on_died()


func _grant_death_rewards() -> void:
	if boss_data == null:
		return
	if boss_data.progression_item != null:
		InventoryManager.register_item(boss_data.progression_item)
		InventoryManager.add_item(boss_data.progression_item, 1)
		EventBus.notice.emit("Obtained %s" % boss_data.progression_item.display_name)
	if boss_data.unique_reward != null:
		InventoryManager.register_item(boss_data.unique_reward)
		InventoryManager.add_item(boss_data.unique_reward, 1)
		EventBus.notice.emit("Obtained %s" % boss_data.unique_reward.display_name)
	EventBus.notice.emit("%s defeated!" % boss_data.display_name)
	if not boss_data.defeat_text.is_empty():
		EventBus.notice.emit("◆ %s" % boss_data.defeat_text)
