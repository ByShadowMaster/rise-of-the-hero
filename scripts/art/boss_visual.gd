extends Node
## Boss-only presentation: composed silhouettes, oversized scale, encounter intro.
## Does not alter boss AI, phases, damage, or rewards.

const FOREST := "res://assets/kenney_mini-forest/Models/GLB format/"
const GRAVE := "res://assets/kenney_graveyard-kit/Models/GLB format/"
const CAVE := "res://assets/kenney_modular-cave-kit/Models/GLB format/"
const CASTLE := "res://assets/kenney_castle-kit/Models/GLB format/"
const MINI := "res://assets/kenney_mini-dungeon/Models/GLB format/"
const PETS := "res://assets/kenney_cube-pets/Models/GLB format/"
const NATURE := "res://assets/kenney_nature-kit/Models/GLTF format/"
const KAY_CHAR := "res://assets/kaykit_adventurers/addons/kaykit_character_pack_adventures/Characters/gltf/"
const KAY_PROP := "res://assets/kaykit_adventurers/addons/kaykit_character_pack_adventures/Assets/gltf/"

var _host: Node3D
var _art_root: Node3D
var _title_label: Label3D
var _aura: MeshInstance3D
var _player: AnimationPlayer
var _intro_done: bool = false


func _ready() -> void:
	_host = get_parent() as Node3D
	if _host == null:
		return
	# Let EnemyVisual skip once BossVisual is present (sibling).
	call_deferred("_build")


func _build() -> void:
	if _host == null:
		return
	_clear_generic_art()
	var boss_id := _boss_id()
	_art_root = Node3D.new()
	_art_root.name = "BossArt"
	_host.add_child(_art_root)
	match boss_id:
		"forest_guardian":
			_build_forest_guardian()
		"spider_queen":
			_build_spider_queen()
		"ancient_knight":
			_build_ancient_knight()
		"demon_general":
			_build_demon_general()
		"demon_king":
			_build_demon_king()
		_:
			_build_fallback()
	_fit_boss_hitboxes(boss_id)
	_fit_health_bar(boss_id)
	_create_aura(boss_id)
	_create_title(boss_id)
	_play_intro(boss_id)
	_start_idle(boss_id)


func _clear_generic_art() -> void:
	var existing := _host.get_node_or_null("ArtModel")
	if existing != null:
		existing.queue_free()
	var model := _host.get_node_or_null("Model")
	if model is Node3D:
		(model as Node3D).visible = false
	var mesh := _host.get_node_or_null("MeshInstance3D")
	if mesh is GeometryInstance3D:
		(mesh as GeometryInstance3D).visible = false


func _build_forest_guardian() -> void:
	# Tall living tree golem: trunk + rock shoulders + pine antlers.
	_add_part(FOREST + "tree-high.glb", Vector3(0, 0, 0), 0.0, Vector3(3.4, 3.6, 3.4))
	_add_part(FOREST + "rocks-high.glb", Vector3(-1.4, 2.2, 0.2), 25.0, Vector3(2.2, 2.0, 2.2))
	_add_part(FOREST + "rocks-high.glb", Vector3(1.4, 2.2, 0.2), -25.0, Vector3(2.2, 2.0, 2.2))
	_add_part(GRAVE + "pine.glb", Vector3(-0.9, 4.6, -0.2), 35.0, Vector3(1.8, 2.2, 1.8))
	_add_part(GRAVE + "pine.glb", Vector3(0.9, 4.6, -0.2), -35.0, Vector3(1.8, 2.2, 1.8))
	_add_part(CAVE + "gate-rock.glb", Vector3(0, 0.1, 0.6), 180.0, Vector3(1.6, 1.2, 1.4))
	_add_part(NATURE + "mushroom_redGroup.glb", Vector3(-1.1, 0.2, 1.0), 10.0, Vector3(2.0, 2.0, 2.0))
	_tint_art(Color(0.35, 0.55, 0.28))


func _build_spider_queen() -> void:
	# Wide low silhouette: oversized crab + brood accents.
	_add_part(PETS + "animal-crab.glb", Vector3(0, 0.15, 0), 180.0, Vector3(5.2, 4.6, 5.2))
	_add_part(PETS + "animal-crab.glb", Vector3(-2.2, 0.05, 1.2), 140.0, Vector3(2.0, 1.8, 2.0))
	_add_part(PETS + "animal-crab.glb", Vector3(2.2, 0.05, 1.2), -140.0, Vector3(2.0, 1.8, 2.0))
	_add_part(FOREST + "rocks-low.glb", Vector3(0, 0, -1.5), 0.0, Vector3(2.8, 2.2, 2.8))
	_add_part(NATURE + "mushroom_tanTall.glb", Vector3(-1.6, 0.1, -1.0), 20.0, Vector3(2.4, 2.4, 2.4))
	_tint_art(Color(0.62, 0.18, 0.58))


func _build_ancient_knight() -> void:
	# Tall armored warrior with two-handed blade.
	_add_part(KAY_CHAR + "Knight.glb", Vector3(0, 0, 0), 180.0, Vector3(2.35, 2.35, 2.35))
	_add_part(KAY_PROP + "sword_2handed.gltf", Vector3(1.15, 1.4, -0.2), 0.0, Vector3(1.8, 1.8, 1.8))
	_add_part(MINI + "banner.glb", Vector3(-1.4, 0, 0.4), 15.0, Vector3(2.2, 2.6, 2.2))
	_add_part(GRAVE + "column-large.glb", Vector3(0, 0, 1.6), 0.0, Vector3(1.4, 1.8, 1.4))
	_tint_art(Color(0.72, 0.74, 0.78))


func _build_demon_general() -> void:
	# Broad warlord: oversized orc + axe + war banners.
	_add_part(MINI + "character-orc.glb", Vector3(0, 0, 0), 180.0, Vector3(3.1, 3.1, 3.1))
	_add_part(KAY_PROP + "axe_2handed.gltf", Vector3(1.4, 1.6, -0.15), -20.0, Vector3(2.0, 2.0, 2.0))
	_add_part(CASTLE + "flag.glb", Vector3(-1.8, 0.2, 0.5), 10.0, Vector3(2.4, 2.8, 2.4))
	_add_part(CASTLE + "flag.glb", Vector3(1.8, 0.2, 0.5), -10.0, Vector3(2.4, 2.8, 2.4))
	_add_part(MINI + "banner.glb", Vector3(0, 0, 1.5), 0.0, Vector3(2.4, 2.8, 2.4))
	_tint_art(Color(0.9, 0.35, 0.28))


func _build_demon_king() -> void:
	# Tall regal horror: vampire core + twin pillars + throne rock.
	_add_part(GRAVE + "character-vampire.glb", Vector3(0, 0, 0), 180.0, Vector3(3.6, 3.6, 3.6))
	_add_part(GRAVE + "column-large.glb", Vector3(-2.4, 0, 0.8), 0.0, Vector3(2.0, 3.2, 2.0))
	_add_part(GRAVE + "column-large.glb", Vector3(2.4, 0, 0.8), 0.0, Vector3(2.0, 3.2, 2.0))
	_add_part(CAVE + "gate-rock.glb", Vector3(0, 0.1, 1.8), 0.0, Vector3(2.4, 1.8, 2.0))
	_add_part(GRAVE + "fire-basket.glb", Vector3(-1.6, 0, -0.8), 0.0, Vector3(2.2, 2.2, 2.2))
	_add_part(GRAVE + "fire-basket.glb", Vector3(1.6, 0, -0.8), 0.0, Vector3(2.2, 2.2, 2.2))
	_add_part(CASTLE + "tower-hexagon-roof.glb", Vector3(0, 5.2, 0), 0.0, Vector3(1.3, 1.1, 1.3))
	_tint_art(Color(0.55, 0.12, 0.48))


func _build_fallback() -> void:
	_add_part(MINI + "character-orc.glb", Vector3.ZERO, 180.0, Vector3(2.5, 2.5, 2.5))


func _add_part(path: String, pos: Vector3, yaw_deg: float, model_scale: Vector3) -> void:
	if not ResourceLoader.exists(path):
		push_warning("BossVisual missing part: %s" % path)
		return
	var packed := load(path) as PackedScene
	if packed == null:
		return
	var node := packed.instantiate()
	_art_root.add_child(node)
	if node is Node3D:
		var n3 := node as Node3D
		n3.position = pos
		n3.rotation_degrees.y = yaw_deg
		n3.scale = model_scale


func _fit_boss_hitboxes(boss_id: String) -> void:
	var profile: Dictionary = _hitbox_for(boss_id)
	_set_capsule(
		_host.get_node_or_null("CollisionShape3D") as CollisionShape3D,
		float(profile.get("body_r", 0.9)),
		float(profile.get("body_h", 2.5)),
		float(profile.get("body_y", 1.25))
	)
	_set_capsule(
		_host.get_node_or_null("HurtboxComponent/CollisionShape3D") as CollisionShape3D,
		float(profile.get("hurt_r", 1.05)),
		float(profile.get("hurt_h", 2.8)),
		float(profile.get("hurt_y", 1.25))
	)
	var hit := _host.get_node_or_null("HitboxComponent/CollisionShape3D") as CollisionShape3D
	if hit != null:
		var sphere := SphereShape3D.new()
		sphere.radius = float(profile.get("hit_r", 1.2))
		hit.shape = sphere
		hit.position = Vector3(
			0.0,
			float(profile.get("hit_y", 1.3)),
			float(profile.get("hit_z", -1.3))
		)


func _hitbox_for(boss_id: String) -> Dictionary:
	match boss_id:
		"forest_guardian":
			return {"body_r": 1.15, "body_h": 3.4, "body_y": 1.7, "hurt_r": 1.35, "hurt_h": 3.7, "hurt_y": 1.7, "hit_r": 1.5, "hit_y": 1.6, "hit_z": -1.6}
		"spider_queen":
			return {"body_r": 1.4, "body_h": 1.6, "body_y": 0.7, "hurt_r": 1.6, "hurt_h": 1.9, "hurt_y": 0.7, "hit_r": 1.5, "hit_y": 0.65, "hit_z": -1.7}
		"ancient_knight":
			return {"body_r": 0.75, "body_h": 2.6, "body_y": 1.35, "hurt_r": 0.9, "hurt_h": 2.85, "hurt_y": 1.35, "hit_r": 1.15, "hit_y": 1.4, "hit_z": -1.4}
		"demon_general":
			return {"body_r": 0.95, "body_h": 3.0, "body_y": 1.55, "hurt_r": 1.15, "hurt_h": 3.3, "hurt_y": 1.55, "hit_r": 1.35, "hit_y": 1.6, "hit_z": -1.55}
		"demon_king":
			return {"body_r": 1.1, "body_h": 3.5, "body_y": 1.8, "hurt_r": 1.3, "hurt_h": 3.8, "hurt_y": 1.8, "hit_r": 1.5, "hit_y": 1.85, "hit_z": -1.7}
		_:
			return {"body_r": 0.9, "body_h": 2.5, "body_y": 1.25, "hurt_r": 1.05, "hurt_h": 2.8, "hurt_y": 1.25, "hit_r": 1.2, "hit_y": 1.3, "hit_z": -1.3}


func _set_capsule(node: CollisionShape3D, radius: float, height: float, y: float) -> void:
	if node == null:
		return
	var capsule := CapsuleShape3D.new()
	capsule.radius = radius
	capsule.height = height
	node.shape = capsule
	node.position = Vector3(0.0, y, 0.0)


func _fit_health_bar(boss_id: String) -> void:
	var bar := _host.get_node_or_null("WorldHealthBar") as Node3D
	if bar == null:
		return
	match boss_id:
		"forest_guardian":
			bar.position.y = 5.2
		"spider_queen":
			bar.position.y = 2.6
		"ancient_knight":
			bar.position.y = 3.4
		"demon_general":
			bar.position.y = 3.9
		"demon_king":
			bar.position.y = 4.8
		_:
			bar.position.y = 3.5


func _create_aura(boss_id: String) -> void:
	_aura = MeshInstance3D.new()
	_aura.name = "BossAura"
	var ring := TorusMesh.new()
	ring.inner_radius = 1.6
	ring.outer_radius = 2.1
	_aura.mesh = ring
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = _aura_color(boss_id)
	mat.emission_enabled = true
	mat.emission = _aura_color(boss_id)
	mat.emission_energy_multiplier = 1.6
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_aura.material_override = mat
	_aura.position = Vector3(0.0, 0.12, 0.0)
	_aura.scale = Vector3(0.2, 0.2, 0.2)
	_art_root.add_child(_aura)


func _aura_color(boss_id: String) -> Color:
	match boss_id:
		"forest_guardian":
			return Color(0.35, 0.85, 0.4, 0.55)
		"spider_queen":
			return Color(0.75, 0.2, 0.85, 0.55)
		"ancient_knight":
			return Color(0.75, 0.78, 0.9, 0.5)
		"demon_general":
			return Color(0.95, 0.35, 0.15, 0.55)
		"demon_king":
			return Color(0.7, 0.15, 0.75, 0.6)
		_:
			return Color(0.9, 0.8, 0.3, 0.5)


func _create_title(boss_id: String) -> void:
	_title_label = Label3D.new()
	_title_label.name = "BossTitle"
	_title_label.text = _display_name(boss_id).to_upper()
	_title_label.font_size = 72
	_title_label.pixel_size = 0.02
	_title_label.outline_size = 10
	_title_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_title_label.modulate = Color(1, 1, 1, 0)
	_title_label.position = Vector3(0.0, _title_y(boss_id), 0.0)
	_host.add_child(_title_label)


func _title_y(boss_id: String) -> float:
	match boss_id:
		"forest_guardian":
			return 5.8
		"spider_queen":
			return 3.2
		"ancient_knight":
			return 3.9
		"demon_general":
			return 4.4
		"demon_king":
			return 5.4
		_:
			return 4.0


func _display_name(boss_id: String) -> String:
	if "boss_data" in _host and _host.get("boss_data") != null:
		var data = _host.boss_data
		if data != null and not String(data.display_name).is_empty():
			return String(data.display_name)
	match boss_id:
		"forest_guardian":
			return "Forest Guardian"
		"spider_queen":
			return "Spider Queen"
		"ancient_knight":
			return "Ancient Knight"
		"demon_general":
			return "Demon General"
		"demon_king":
			return "Demon King"
		_:
			return "Boss"


func _play_intro(boss_id: String) -> void:
	if _intro_done or _art_root == null:
		return
	_intro_done = true
	_art_root.scale = Vector3(0.15, 0.05, 0.15)
	_art_root.position.y = -1.5
	if _aura != null:
		_aura.scale = Vector3(0.1, 0.1, 0.1)
	var rise := create_tween()
	rise.set_parallel(true)
	rise.tween_property(_art_root, "scale", Vector3.ONE, 1.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	rise.tween_property(_art_root, "position:y", 0.0, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if _aura != null:
		var aura_scale := Vector3(1.8, 1.0, 1.8)
		if boss_id == "spider_queen":
			aura_scale = Vector3(2.6, 1.0, 2.6)
		elif boss_id == "demon_king":
			aura_scale = Vector3(2.4, 1.0, 2.4)
		rise.tween_property(_aura, "scale", aura_scale, 1.25)
	if _title_label != null:
		rise.tween_property(_title_label, "modulate:a", 1.0, 0.55).set_delay(0.35)
		rise.chain().tween_property(_title_label, "modulate:a", 0.0, 0.8).set_delay(1.4)
	EventBus.notice.emit("%s appears!" % _display_name(boss_id))


func _start_idle(boss_id: String) -> void:
	_player = _find_animation_player(_art_root)
	if _player == null:
		return
	var preferred := "Idle" if boss_id == "ancient_knight" else "idle"
	var clip := _resolve_clip([preferred, "idle", "Idle", "Unarmed_Idle", "static"])
	if clip.is_empty():
		return
	var anim := _player.get_animation(clip)
	if anim != null:
		anim.loop_mode = Animation.LOOP_LINEAR
	_player.play(clip)


func _tint_art(color: Color) -> void:
	if _art_root == null:
		return
	_tint_node(_art_root, color)


func _tint_node(node: Node, color: Color) -> void:
	if node is GeometryInstance3D:
		var gi := node as GeometryInstance3D
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.72
		gi.material_override = mat
	for child in node.get_children():
		_tint_node(child, color)


func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null


func _resolve_clip(candidates: Array) -> String:
	if _player == null:
		return ""
	var list := _player.get_animation_list()
	for key_v in candidates:
		var key := String(key_v)
		for full_name in list:
			var bare := String(full_name)
			if bare.contains("/"):
				bare = bare.get_slice("/", bare.get_slice_count("/") - 1)
			if bare == key or String(full_name) == key:
				return String(full_name)
	return ""


func _boss_id() -> String:
	if "boss_data" in _host and _host.get("boss_data") != null:
		return String(_host.boss_data.id)
	if "enemy_data" in _host and _host.get("enemy_data") != null:
		return String(_host.enemy_data.id)
	return String(_host.name).to_lower()


func play_death() -> void:
	## Presentation-only death: shrink boss art, then free host.
	set_process(false)
	if _title_label != null:
		_title_label.visible = false
	var wait := 0.55
	if _player != null:
		var clip := _resolve_clip(["die", "Death_A", "Death_B", "gesture-negative"])
		if not clip.is_empty():
			var anim := _player.get_animation(clip)
			if anim != null:
				anim.loop_mode = Animation.LOOP_NONE
				wait = maxf(0.4, anim.length)
			_player.play(clip)
	var tween := create_tween()
	if _art_root != null:
		tween.tween_property(_art_root, "scale", Vector3(0.2, 0.05, 0.2), wait * 0.7)
	tween.tween_property(_host, "scale", Vector3(0.05, 0.05, 0.05), 0.2)
	tween.tween_callback(_host.queue_free)


func _process(delta: float) -> void:
	if _aura != null:
		_aura.rotate_y(delta * 0.8)
