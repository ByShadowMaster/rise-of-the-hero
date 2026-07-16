extends Node
## Visual-only NPC presentation: unique mesh, idle loop, interaction / quest markers.
## Does not alter dialogue, shops, quests, or collision.

const VisualModelHelper = preload("res://scripts/art/visual_model.gd")
const BLOCKY := "res://assets/kenney_blocky-characters/Models/GLB format/"
const GRAVE := "res://assets/kenney_graveyard-kit/Models/GLB format/"
const FOREST := "res://assets/kenney_mini-forest/Models/GLB format/"
const KAY := "res://assets/kaykit_adventurers/addons/kaykit_character_pack_adventures/Characters/gltf/"

const MARKER_IDLE := Color(0.92, 0.88, 0.55, 0.85)
const MARKER_FOCUS := Color(0.95, 0.95, 1.0, 1.0)
const MARKER_QUEST := Color(1.0, 0.82, 0.2, 1.0)
const MARKER_TURN_IN := Color(0.35, 0.85, 1.0, 1.0)

var _host: Node3D
var _art: Node3D
var _marker_root: Node3D
var _marker_label: Label3D
var _focused: bool = false
var _bob_t: float = 0.0
var _marker_base_y: float = 2.35
var _preferred_idle: String = "Idle"
var _motion_state: StringName = &"idle"
var _anim_player: AnimationPlayer


func _ready() -> void:
	_host = get_parent() as Node3D
	if _host == null:
		return
	_bob_t = float(hash(String(_host.name)) % 1000) * 0.01
	_ensure_marker()
	_attach_model()
	_wire_interactable()
	_wire_quest_signals()
	call_deferred("_refresh_marker")


func _process(delta: float) -> void:
	_bob_t += delta
	if _marker_root != null and _marker_root.visible:
		_marker_root.position.y = _marker_base_y + sin(_bob_t * 2.4) * 0.08
		_marker_root.rotation.y += delta * 1.2


func _attach_model() -> void:
	var npc_id := _npc_id()
	var entry: Dictionary = _entry_for(npc_id)
	_art = VisualModelHelper.attach(
		_host,
		String(entry["path"]),
		Vector3(0.0, float(entry.get("y", 0.0)), 0.0),
		float(entry.get("yaw", 180.0)),
		entry.get("scale", Vector3.ONE) as Vector3,
		PackedStringArray(["MeshInstance3D"])
	)
	if _art == null:
		return
	_preferred_idle = String(entry.get("idle", "Idle"))
	_anim_player = _find_animation_player(_art)
	_play_idle(_art, _preferred_idle)
	_fit_name_label(float(entry.get("label_y", 2.15)))


func set_motion_state(state: StringName) -> void:
	if state == _motion_state:
		return
	_motion_state = state
	if _art == null:
		return
	if _anim_player == null:
		_anim_player = _find_animation_player(_art)
	if _anim_player == null:
		return
	match String(state):
		"walk":
			var walk := _resolve_clip(_anim_player, PackedStringArray(["Walk", "walk", "Running_A", "Run", "run"]))
			if not walk.is_empty():
				_play_clip(_anim_player, walk)
				return
			_play_idle(_art, _preferred_idle)
		"sleep":
			var sleep := _resolve_clip(_anim_player, PackedStringArray(["Sleep", "sleep", "Lie_Idle", "Death", "Idle_B"]))
			if not sleep.is_empty():
				_play_clip(_anim_player, sleep)
				return
			_play_idle(_art, _preferred_idle)
		_:
			_play_idle(_art, _preferred_idle)


func _play_clip(player: AnimationPlayer, clip: String) -> void:
	var anim := player.get_animation(clip)
	if anim != null:
		anim.loop_mode = Animation.LOOP_LINEAR
	player.play(clip)


func _resolve_clip(player: AnimationPlayer, preferred_keys: PackedStringArray) -> String:
	var list := player.get_animation_list()
	for key in preferred_keys:
		for full_name in list:
			if _animation_basename(String(full_name)) == key or String(full_name) == key:
				return String(full_name)
	for full_name in list:
		var bare := _animation_basename(String(full_name)).to_lower()
		for key in preferred_keys:
			if bare.contains(String(key).to_lower()):
				return String(full_name)
	return ""


func _entry_for(npc_id: String) -> Dictionary:
	# Unique identity per role. Scales tuned so adult height ≈ 1.7–1.9m.
	match npc_id:
		"village_elder":
			return {
				"path": GRAVE + "character-keeper.glb",
				"scale": Vector3(1.55, 1.55, 1.55),
				"yaw": 180.0,
				"idle": "idle",
				"label_y": 2.35,
			}
		"merchant":
			return {
				"path": KAY + "Rogue.glb",
				"scale": Vector3(1.05, 1.05, 1.05),
				"yaw": 180.0,
				"idle": "Idle",
				"label_y": 2.2,
			}
		"blacksmith":
			return {
				"path": KAY + "Barbarian.glb",
				"scale": Vector3(1.12, 1.12, 1.12),
				"yaw": 180.0,
				"idle": "Idle",
				"label_y": 2.35,
			}
		"healer":
			return {
				"path": GRAVE + "character-ghost.glb",
				"scale": Vector3(1.5, 1.5, 1.5),
				"yaw": 180.0,
				"idle": "idle",
				"label_y": 2.3,
			}
		"alchemist":
			return {
				"path": KAY + "Mage.glb",
				"scale": Vector3(1.05, 1.05, 1.05),
				"yaw": 180.0,
				"idle": "Idle",
				"label_y": 2.25,
			}
		"guard_captain":
			return {
				"path": KAY + "Knight.glb",
				"scale": Vector3(1.1, 1.1, 1.1),
				"yaw": 180.0,
				"idle": "Idle",
				"label_y": 2.3,
			}
		"farmer":
			return {
				"path": BLOCKY + "character-e.glb",
				"scale": Vector3(1.42, 1.42, 1.42),
				"yaw": 180.0,
				"idle": "idle",
				"label_y": 2.2,
			}
		"hunter":
			return {
				"path": FOREST + "character-archer.glb",
				"scale": Vector3(1.5, 1.5, 1.5),
				"yaw": 180.0,
				"idle": "idle",
				"label_y": 2.25,
			}
		"scholar":
			return {
				"path": BLOCKY + "character-m.glb",
				"scale": Vector3(1.4, 1.4, 1.4),
				"yaw": 180.0,
				"idle": "idle",
				"label_y": 2.2,
			}
		"seer":
			return {
				"path": GRAVE + "character-vampire.glb",
				"scale": Vector3(1.52, 1.52, 1.52),
				"yaw": 180.0,
				"idle": "idle",
				"label_y": 2.35,
			}
		_:
			return {
				"path": BLOCKY + "character-a.glb",
				"scale": Vector3(1.4, 1.4, 1.4),
				"yaw": 180.0,
				"idle": "idle",
				"label_y": 2.2,
			}


func _play_idle(root: Node, preferred: String) -> void:
	var player := _find_animation_player(root)
	if player == null:
		return
	var clip := _resolve_idle_clip(player, preferred)
	if clip.is_empty():
		return
	var anim := player.get_animation(clip)
	if anim != null:
		anim.loop_mode = Animation.LOOP_LINEAR
	player.play(clip)


func _resolve_idle_clip(player: AnimationPlayer, preferred: String) -> String:
	var list := player.get_animation_list()
	var preferred_keys: PackedStringArray = PackedStringArray([
		preferred,
		"Idle",
		"idle",
		"Unarmed_Idle",
		"2H_Melee_Idle",
		"static",
	])
	for key in preferred_keys:
		if key.is_empty():
			continue
		for full_name in list:
			if _animation_basename(String(full_name)) == key or String(full_name) == key:
				return String(full_name)
	for full_name in list:
		var bare := _animation_basename(String(full_name)).to_lower()
		if bare.contains("idle") and not bare.contains("jump") and not bare.contains("lie"):
			return String(full_name)
	if list.size() > 0:
		return String(list[0])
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


func _fit_name_label(label_y: float) -> void:
	var name_label := _host.get_node_or_null("NameLabel")
	if name_label is Label3D:
		(name_label as Label3D).position.y = label_y
	_marker_base_y = label_y + 0.35
	if _marker_root != null:
		_marker_root.position.y = _marker_base_y


func _ensure_marker() -> void:
	_marker_root = _host.get_node_or_null("InteractionMarker") as Node3D
	if _marker_root == null:
		_marker_root = Node3D.new()
		_marker_root.name = "InteractionMarker"
		_host.add_child(_marker_root)
	_marker_root.position = Vector3(0.0, _marker_base_y, 0.0)

	_marker_label = _marker_root.get_node_or_null("MarkerLabel") as Label3D
	if _marker_label == null:
		_marker_label = Label3D.new()
		_marker_label.name = "MarkerLabel"
		_marker_root.add_child(_marker_label)
	_marker_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_marker_label.font_size = 64
	_marker_label.pixel_size = 0.012
	_marker_label.outline_size = 8
	_marker_label.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	_marker_label.vertical_alignment = VerticalAlignment.VERTICAL_ALIGNMENT_CENTER
	_marker_label.text = "!"
	_marker_label.modulate = MARKER_IDLE


func _wire_interactable() -> void:
	var interactable := _host.get_node_or_null("InteractableComponent")
	if interactable == null:
		return
	if interactable.has_signal("focused"):
		interactable.focused.connect(_on_focused)
	if interactable.has_signal("unfocused"):
		interactable.unfocused.connect(_on_unfocused)


func _wire_quest_signals() -> void:
	if QuestManager == null:
		return
	if not QuestManager.quest_accepted.is_connected(_on_quest_changed):
		QuestManager.quest_accepted.connect(_on_quest_changed)
	if not QuestManager.quest_completed.is_connected(_on_quest_changed):
		QuestManager.quest_completed.connect(_on_quest_changed)
	if not QuestManager.quest_progressed.is_connected(_on_quest_changed):
		QuestManager.quest_progressed.connect(_on_quest_changed)


func _on_focused() -> void:
	_focused = true
	_refresh_marker()


func _on_unfocused() -> void:
	_focused = false
	_refresh_marker()


func _on_quest_changed(_quest_id: StringName = &"") -> void:
	_refresh_marker()


func _refresh_marker() -> void:
	if _marker_label == null or _marker_root == null:
		return
	var turn_in := _has_turn_in()
	var offer := _has_offerable_quest()
	if turn_in:
		_marker_root.visible = true
		_marker_label.text = "?"
		_marker_label.modulate = MARKER_TURN_IN
	elif offer:
		_marker_root.visible = true
		_marker_label.text = "!"
		_marker_label.modulate = MARKER_QUEST
	elif _focused:
		_marker_root.visible = true
		_marker_label.text = "◆"
		_marker_label.modulate = MARKER_FOCUS
	else:
		# Always show a subtle role marker so NPCs read as interactable.
		_marker_root.visible = true
		_marker_label.text = "·"
		_marker_label.modulate = MARKER_IDLE


func _has_offerable_quest() -> bool:
	var ids := _offered_quest_ids()
	for quest_id in ids:
		if QuestManager.can_accept(quest_id):
			return true
	return false


func _has_turn_in() -> bool:
	var npc_id := StringName(_npc_id())
	var ids := _offered_quest_ids()
	for quest_id in ids:
		if QuestManager.can_turn_in(quest_id, npc_id):
			return true
	# Also allow turn-in when this NPC is the delivery target of any active quest.
	for quest_id in QuestManager.active_quests.keys():
		if QuestManager.can_turn_in(quest_id, npc_id):
			return true
	return false


func _npc_id() -> String:
	if _host != null and "npc_id" in _host:
		return String(_host.get("npc_id"))
	return ""


func _offered_quest_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	if _host == null or not ("offered_quest_ids" in _host):
		return out
	var raw: Variant = _host.get("offered_quest_ids")
	if raw is Array:
		for item in raw:
			out.append(item as StringName)
	return out
