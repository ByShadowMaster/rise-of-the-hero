extends Node
## Visual-only enemy presentation: unique mesh, loco/attack/death clips, hitbox fit.
## Does not change damage, AI, cooldowns, or loot logic.

const VisualModelHelper = preload("res://scripts/art/visual_model.gd")

const PETS := "res://assets/kenney_cube-pets/Models/GLB format/"
const GRAVE := "res://assets/kenney_graveyard-kit/Models/GLB format/"
const FOREST := "res://assets/kenney_mini-forest/Models/GLB format/"
const MINI_DUNGEON := "res://assets/kenney_mini-dungeon/Models/GLB format/"
const KAY := "res://assets/kaykit_adventurers/addons/kaykit_character_pack_adventures/Characters/gltf/"

var _host: CharacterBody3D
var _art: Node3D
var _player: AnimationPlayer
var _hitbox: HitboxComponent
var _health: HealthComponent
var _entry: Dictionary = {}
var _was_attacking: bool = false
var _busy: bool = false
var _dead: bool = false
var _current_clip: String = ""


func _ready() -> void:
	_host = get_parent() as CharacterBody3D
	if _host == null:
		return
	call_deferred("_setup")


func _setup() -> void:
	if _host == null:
		return
	# Bosses use BossVisual for unique composed silhouettes.
	if _host.get_node_or_null("BossVisual") != null:
		return
	_hitbox = _host.get_node_or_null("HitboxComponent") as HitboxComponent
	_health = _host.get_node_or_null("HealthComponent") as HealthComponent
	var enemy_id := _resolve_enemy_id()
	_entry = _entry_for(enemy_id)
	var model := _host.get_node_or_null("Model")
	if model is Node3D:
		(model as Node3D).visible = false
	VisualModelHelper.hide_placeholder_meshes(_host, PackedStringArray(["MeshInstance3D"]))
	_art = VisualModelHelper.attach(
		_host,
		String(_entry["path"]),
		Vector3(0.0, float(_entry.get("y", 0.0)), 0.0),
		float(_entry.get("yaw", 180.0)),
		_entry.get("scale", Vector3.ONE) as Vector3,
		PackedStringArray([])
	)
	if _art != null:
		_player = _find_animation_player(_art)
		_apply_tint(Color(_entry.get("tint", Color.WHITE)))
		_play_clip(String(_entry.get("idle", "idle")), true)
	_fit_hitboxes(_entry.get("hitbox", {}) as Dictionary)
	_fit_health_bar(float(_entry.get("hp_bar_y", 1.7)))
	if _health != null and not _health.damaged.is_connected(_on_damaged):
		_health.damaged.connect(_on_damaged)


func _process(_delta: float) -> void:
	if _dead or _host == null or _busy:
		return
	_update_attack_visual()
	_update_locomotion_visual()


func play_death() -> void:
	## Called from EnemyBase presentation hook. Handles free after death clip.
	if _dead:
		return
	_dead = true
	_busy = true
	set_process(false)
	var clip := _resolve_clip([
		String(_entry.get("death", "die")),
		"die",
		"Death_A",
		"Death_B",
		"gesture-negative",
	])
	var wait := 0.45
	if _player != null and not clip.is_empty():
		var anim := _player.get_animation(clip)
		if anim != null:
			anim.loop_mode = Animation.LOOP_NONE
			wait = maxf(0.35, anim.length)
		_play_clip(clip, false)
	else:
		_squash_death_fallback()
		wait = 0.4
	var tween := create_tween()
	tween.tween_interval(wait * 0.65)
	tween.tween_property(_host, "scale", Vector3(0.05, 0.05, 0.05), 0.2)
	tween.tween_callback(_host.queue_free)


func _update_attack_visual() -> void:
	if _hitbox == null:
		return
	var attacking := _hitbox.active
	if attacking and not _was_attacking:
		_play_attack()
	_was_attacking = attacking


func _play_attack() -> void:
	if _busy or _dead:
		return
	var clip := _resolve_clip([
		String(_entry.get("attack", "")),
		"attack-melee-right",
		"attack-melee-left",
		"1H_Melee_Attack_Chop",
		"Unarmed_Melee_Attack_Punch_A",
		"gesture-negative",
		"eat",
	])
	if clip.is_empty():
		_lunge_fallback()
		return
	_busy = true
	_play_clip(clip, false)
	var anim := _player.get_animation(clip) if _player else null
	var wait := 0.35 if anim == null else maxf(0.25, anim.length)
	get_tree().create_timer(wait).timeout.connect(_on_attack_finished, CONNECT_ONE_SHOT)


func _on_attack_finished() -> void:
	_busy = false
	if not _dead:
		_play_clip(String(_entry.get("idle", "idle")), true)


func _update_locomotion_visual() -> void:
	if _player == null or _busy or _dead:
		return
	var speed_sq := Vector3(_host.velocity.x, 0.0, _host.velocity.z).length_squared()
	if speed_sq > 0.35:
		var run_clip := _resolve_clip([
			String(_entry.get("run", "")),
			"run",
			"sprint",
			"Running_A",
			"walk",
			"Walking_A",
		])
		_play_clip(run_clip if not run_clip.is_empty() else String(_entry.get("idle", "idle")), true)
	elif speed_sq > 0.04:
		var walk_clip := _resolve_clip([
			String(_entry.get("walk", "")),
			"walk",
			"Walking_A",
			"Walking_B",
		])
		_play_clip(walk_clip if not walk_clip.is_empty() else String(_entry.get("idle", "idle")), true)
	else:
		_play_clip(String(_entry.get("idle", "idle")), true)


func _on_damaged(_info: DamageInfo) -> void:
	if _dead or _art == null:
		return
	_flash_meshes(Color(1.0, 0.35, 0.35), 0.12)


func _flash_meshes(color: Color, restore_time: float) -> void:
	var meshes: Array[GeometryInstance3D] = []
	_collect_meshes(_art, meshes)
	for gi in meshes:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.7
		gi.material_override = mat
	get_tree().create_timer(restore_time).timeout.connect(_restore_tint, CONNECT_ONE_SHOT)


func _restore_tint() -> void:
	if _dead or _art == null:
		return
	_apply_tint(Color(_entry.get("tint", Color.WHITE)))


func _collect_meshes(node: Node, out: Array[GeometryInstance3D]) -> void:
	if node is GeometryInstance3D:
		out.append(node as GeometryInstance3D)
	for child in node.get_children():
		_collect_meshes(child, out)


func _entry_for(enemy_id: String) -> Dictionary:
	match enemy_id:
		"slime":
			return {
				"path": PETS + "animal-caterpillar.glb",
				"scale": Vector3(2.4, 2.4, 2.4),
				"y": 0.05,
				"yaw": 180.0,
				"idle": "idle",
				"walk": "walk",
				"run": "run",
				"attack": "gesture-negative",
				"death": "gesture-negative",
				"tint": Color(0.45, 0.95, 0.4),
				"hp_bar_y": 1.35,
				"hitbox": {
					"body_radius": 0.55,
					"body_height": 0.9,
					"body_y": 0.45,
					"hurt_radius": 0.65,
					"hurt_height": 1.0,
					"hurt_y": 0.45,
					"hit_radius": 0.7,
					"hit_y": 0.4,
					"hit_z": -0.75,
				},
			}
		"wolf":
			return {
				"path": PETS + "animal-fox.glb",
				"scale": Vector3(2.6, 2.6, 2.6),
				"y": 0.0,
				"yaw": 180.0,
				"idle": "idle",
				"walk": "walk",
				"run": "run",
				"attack": "gesture-negative",
				"death": "gesture-negative",
				"tint": Color(0.75, 0.72, 0.7),
				"hp_bar_y": 1.55,
				"hitbox": {
					"body_radius": 0.5,
					"body_height": 1.1,
					"body_y": 0.55,
					"hurt_radius": 0.6,
					"hurt_height": 1.25,
					"hurt_y": 0.55,
					"hit_radius": 0.7,
					"hit_y": 0.5,
					"hit_z": -0.95,
				},
			}
		"spider", "spider_queen":
			var sc := 2.8 if enemy_id == "spider" else 3.6
			return {
				"path": PETS + "animal-crab.glb",
				"scale": Vector3(sc, sc, sc),
				"y": 0.05,
				"yaw": 180.0,
				"idle": "idle",
				"walk": "walk",
				"run": "run",
				"attack": "gesture-negative",
				"death": "gesture-negative",
				"tint": Color(0.55, 0.2, 0.55) if enemy_id == "spider_queen" else Color(0.35, 0.3, 0.28),
				"hp_bar_y": 1.4 if enemy_id == "spider" else 2.0,
				"hitbox": {
					"body_radius": 0.7 if enemy_id == "spider" else 1.0,
					"body_height": 0.85 if enemy_id == "spider" else 1.2,
					"body_y": 0.4 if enemy_id == "spider" else 0.55,
					"hurt_radius": 0.85 if enemy_id == "spider" else 1.15,
					"hurt_height": 1.0 if enemy_id == "spider" else 1.4,
					"hurt_y": 0.4 if enemy_id == "spider" else 0.55,
					"hit_radius": 0.8 if enemy_id == "spider" else 1.1,
					"hit_y": 0.35 if enemy_id == "spider" else 0.5,
					"hit_z": -0.9 if enemy_id == "spider" else -1.2,
				},
			}
		"skeleton":
			return {
				"path": GRAVE + "character-skeleton.glb",
				"scale": Vector3(1.65, 1.65, 1.65),
				"y": 0.0,
				"yaw": 180.0,
				"idle": "idle",
				"walk": "walk",
				"run": "sprint",
				"attack": "attack-melee-right",
				"death": "die",
				"hp_bar_y": 2.15,
				"hitbox": {
					"body_radius": 0.4,
					"body_height": 1.7,
					"body_y": 0.9,
					"hurt_radius": 0.5,
					"hurt_height": 1.85,
					"hurt_y": 0.9,
					"hit_radius": 0.7,
					"hit_y": 1.0,
					"hit_z": -0.95,
				},
			}
		"demon", "demon_general":
			return {
				"path": MINI_DUNGEON + "character-orc.glb",
				"scale": Vector3(2.0, 2.0, 2.0) if enemy_id == "demon" else Vector3(2.35, 2.35, 2.35),
				"y": 0.0,
				"yaw": 180.0,
				"idle": "idle",
				"walk": "walk",
				"run": "sprint",
				"attack": "attack-melee-right",
				"death": "die",
				"tint": Color(0.85, 0.45, 0.4),
				"hp_bar_y": 2.4 if enemy_id == "demon" else 2.8,
				"hitbox": {
					"body_radius": 0.55 if enemy_id == "demon" else 0.7,
					"body_height": 1.9 if enemy_id == "demon" else 2.3,
					"body_y": 1.0 if enemy_id == "demon" else 1.2,
					"hurt_radius": 0.65 if enemy_id == "demon" else 0.85,
					"hurt_height": 2.05 if enemy_id == "demon" else 2.5,
					"hurt_y": 1.0 if enemy_id == "demon" else 1.2,
					"hit_radius": 0.85 if enemy_id == "demon" else 1.05,
					"hit_y": 1.05 if enemy_id == "demon" else 1.25,
					"hit_z": -1.05 if enemy_id == "demon" else -1.25,
				},
			}
		"demon_king":
			return {
				"path": GRAVE + "character-vampire.glb",
				"scale": Vector3(2.7, 2.7, 2.7),
				"y": 0.0,
				"yaw": 180.0,
				"idle": "idle",
				"walk": "walk",
				"run": "sprint",
				"attack": "attack-melee-right",
				"death": "die",
				"tint": Color(0.7, 0.25, 0.55),
				"hp_bar_y": 3.1,
				"hitbox": {
					"body_radius": 0.8,
					"body_height": 2.6,
					"body_y": 1.35,
					"hurt_radius": 0.95,
					"hurt_height": 2.8,
					"hurt_y": 1.35,
					"hit_radius": 1.15,
					"hit_y": 1.4,
					"hit_z": -1.35,
				},
			}
		"forest_guardian":
			return {
				"path": FOREST + "tree-high.glb",
				"scale": Vector3(2.8, 2.5, 2.8),
				"y": 0.0,
				"yaw": 0.0,
				"idle": "static",
				"attack": "static",
				"death": "static",
				"hp_bar_y": 3.4,
				"hitbox": {
					"body_radius": 0.9,
					"body_height": 2.8,
					"body_y": 1.4,
					"hurt_radius": 1.05,
					"hurt_height": 3.0,
					"hurt_y": 1.4,
					"hit_radius": 1.2,
					"hit_y": 1.3,
					"hit_z": -1.3,
				},
			}
		"ancient_knight":
			return {
				"path": KAY + "Knight.glb",
				"scale": Vector3(1.55, 1.55, 1.55),
				"y": 0.0,
				"yaw": 180.0,
				"idle": "Idle",
				"walk": "Walking_A",
				"run": "Running_A",
				"attack": "1H_Melee_Attack_Chop",
				"death": "Death_A",
				"hp_bar_y": 2.4,
				"hitbox": {
					"body_radius": 0.55,
					"body_height": 2.0,
					"body_y": 1.05,
					"hurt_radius": 0.65,
					"hurt_height": 2.2,
					"hurt_y": 1.05,
					"hit_radius": 0.85,
					"hit_y": 1.1,
					"hit_z": -1.1,
				},
			}
		_:
			return {
				"path": PETS + "animal-hog.glb",
				"scale": Vector3(2.2, 2.2, 2.2),
				"y": 0.0,
				"yaw": 180.0,
				"idle": "idle",
				"walk": "walk",
				"run": "run",
				"attack": "gesture-negative",
				"death": "gesture-negative",
				"hp_bar_y": 1.5,
				"hitbox": {
					"body_radius": 0.55,
					"body_height": 1.2,
					"body_y": 0.6,
					"hurt_radius": 0.65,
					"hurt_height": 1.35,
					"hurt_y": 0.6,
					"hit_radius": 0.75,
					"hit_y": 0.55,
					"hit_z": -0.9,
				},
			}


func _fit_hitboxes(profile: Dictionary) -> void:
	if profile.is_empty() or _host == null:
		return
	_set_capsule(
		_host.get_node_or_null("CollisionShape3D") as CollisionShape3D,
		float(profile.get("body_radius", 0.45)),
		float(profile.get("body_height", 1.4)),
		float(profile.get("body_y", 0.7))
	)
	_set_capsule(
		_host.get_node_or_null("HurtboxComponent/CollisionShape3D") as CollisionShape3D,
		float(profile.get("hurt_radius", 0.55)),
		float(profile.get("hurt_height", 1.55)),
		float(profile.get("hurt_y", 0.7))
	)
	var hit_shape := _host.get_node_or_null("HitboxComponent/CollisionShape3D") as CollisionShape3D
	if hit_shape != null:
		var sphere := SphereShape3D.new()
		sphere.radius = float(profile.get("hit_radius", 0.65))
		hit_shape.shape = sphere
		hit_shape.position = Vector3(
			0.0,
			float(profile.get("hit_y", 0.7)),
			float(profile.get("hit_z", -0.7))
		)


func _set_capsule(node: CollisionShape3D, radius: float, height: float, y: float) -> void:
	if node == null:
		return
	var capsule := CapsuleShape3D.new()
	capsule.radius = radius
	capsule.height = height
	node.shape = capsule
	node.position = Vector3(0.0, y, 0.0)


func _fit_health_bar(y: float) -> void:
	var bar := _host.get_node_or_null("WorldHealthBar") as Node3D
	if bar != null:
		bar.position.y = y


func _apply_tint(color: Color) -> void:
	if _art == null:
		return
	if color.is_equal_approx(Color.WHITE):
		_clear_tint(_art)
		return
	_tint_node(_art, color)


func _clear_tint(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).material_override = null
	for child in node.get_children():
		_clear_tint(child)


func _tint_node(node: Node, color: Color) -> void:
	if node is GeometryInstance3D:
		var gi := node as GeometryInstance3D
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.75
		gi.material_override = mat
	for child in node.get_children():
		_tint_node(child, color)


func _play_clip(preferred: String, looping: bool) -> void:
	if _player == null:
		return
	var clip := _resolve_clip([preferred])
	if clip.is_empty():
		return
	if _current_clip == clip and _player.is_playing():
		return
	var anim := _player.get_animation(clip)
	if anim != null:
		anim.loop_mode = Animation.LOOP_LINEAR if looping else Animation.LOOP_NONE
	_player.play(clip)
	_current_clip = clip


func _resolve_clip(candidates: Array) -> String:
	if _player == null:
		return ""
	var list := _player.get_animation_list()
	for key_v in candidates:
		var key := String(key_v)
		if key.is_empty():
			continue
		for full_name in list:
			if _animation_basename(String(full_name)) == key or String(full_name) == key:
				return String(full_name)
	return ""


func _animation_basename(animation_name: String) -> String:
	if animation_name.contains("/"):
		return animation_name.get_slice("/", animation_name.get_slice_count("/") - 1)
	return animation_name


func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null


func _lunge_fallback() -> void:
	if _art == null:
		return
	_busy = true
	var tween := create_tween()
	tween.tween_property(_art, "position:z", _art.position.z - 0.35, 0.08)
	tween.tween_property(_art, "position:z", _art.position.z, 0.12)
	tween.tween_callback(_on_attack_finished)


func _squash_death_fallback() -> void:
	if _art == null:
		return
	var tween := create_tween()
	tween.tween_property(_art, "scale", Vector3(1.3, 0.2, 1.3), 0.2)


func _resolve_enemy_id() -> String:
	if "enemy_data" in _host and _host.get("enemy_data") != null:
		return String(_host.enemy_data.id)
	return String(_host.name).to_lower()
