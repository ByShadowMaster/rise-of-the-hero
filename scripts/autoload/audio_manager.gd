extends Node
## Central audio router. Paths live in AudioCatalog — swap WAV files in place to replace assets.

const SFX_POOL_SIZE: int = 12

var music_player: AudioStreamPlayer
var ambient_player: AudioStreamPlayer
var ambient_secondary_player: AudioStreamPlayer
var sfx_players: Array[AudioStreamPlayer] = []
var _sfx_index: int = 0

var music_volume_db: float = 0.0
var sfx_volume_db: float = 0.0
var ambient_volume_db: float = -6.0
var ambient_secondary_volume_db: float = -10.0

var _library: Dictionary = {}
var _current_area: StringName = &""
var _boss_music_active: bool = false
var _ui_click_cooldown: float = 0.0
var _primary_ambient_id: StringName = &""
var _secondary_ambient_id: StringName = &""


func _ready() -> void:
	music_player = _make_player("MusicPlayer", &"Music")
	ambient_player = _make_player("AmbientPlayer", &"Ambient")
	ambient_secondary_player = _make_player("AmbientSecondaryPlayer", &"Ambient")
	for i in SFX_POOL_SIZE:
		sfx_players.append(_make_player("SFXPlayer_%d" % i, &"SFX"))
	_load_library()
	_connect_gameplay_signals()
	call_deferred("_hook_existing_buttons")
	get_tree().node_added.connect(_on_node_added)


func _make_player(player_name: String, bus: StringName) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = player_name
	player.bus = bus
	add_child(player)
	return player


func _process(delta: float) -> void:
	if _ui_click_cooldown > 0.0:
		_ui_click_cooldown = maxf(0.0, _ui_click_cooldown - delta)


func _load_library() -> void:
	_library.clear()
	for sound_id in AudioCatalog.all_ids():
		var path := AudioCatalog.path_for(sound_id)
		if path.is_empty():
			continue
		if not ResourceLoader.exists(path):
			push_warning("AudioManager missing sound: %s (%s)" % [String(sound_id), path])
			continue
		var stream := load(path) as AudioStream
		if stream == null:
			push_warning("AudioManager failed to load: %s" % path)
			continue
		_library[sound_id] = _prepare_stream(sound_id, stream)


func reload_library() -> void:
	_load_library()


func register_sound(sound_id: StringName, stream: AudioStream, loop: bool = false) -> void:
	if stream == null or sound_id == &"":
		return
	if loop and stream is AudioStreamWAV:
		var wav := (stream as AudioStreamWAV).duplicate() as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		_library[sound_id] = wav
	else:
		_library[sound_id] = stream


func _prepare_stream(sound_id: StringName, stream: AudioStream) -> AudioStream:
	if not AudioCatalog.should_loop(sound_id):
		return stream
	if stream is AudioStreamWAV:
		var wav := (stream as AudioStreamWAV).duplicate() as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = 0
		return wav
	return stream


func _connect_gameplay_signals() -> void:
	EventBus.damage_dealt.connect(_on_damage_dealt)
	EventBus.enemy_died.connect(_on_enemy_died)
	EventBus.player_died.connect(_on_player_died)
	EventBus.player_leveled_up.connect(_on_player_leveled_up)
	EventBus.boss_encounter_started.connect(_on_boss_encounter_started)
	EventBus.boss_defeated.connect(_on_boss_defeated)
	EventBus.area_entered.connect(_on_area_entered)
	EventBus.shop_requested.connect(_on_shop_requested)
	EventBus.inventory_opened.connect(_on_inventory_opened)
	EventBus.inventory_closed.connect(_on_inventory_closed)
	EventBus.quest_completed.connect(_on_quest_completed)


func play_music(stream: AudioStream, fade_in: bool = false) -> void:
	if stream == null:
		return
	music_player.stream = stream
	music_player.volume_db = music_volume_db
	music_player.play()
	if fade_in:
		music_player.volume_db = -40.0
		var tween := create_tween()
		tween.tween_property(music_player, "volume_db", music_volume_db, 1.0)


func play_music_id(sound_id: StringName, fade_in: bool = false) -> void:
	play_music(get_stream(sound_id), fade_in)


func stop_music() -> void:
	music_player.stop()


func play_ambient(stream: AudioStream, fade_in: bool = true) -> void:
	_play_on_ambient_player(ambient_player, stream, ambient_volume_db, fade_in)


func play_ambient_id(sound_id: StringName, fade_in: bool = true) -> void:
	_primary_ambient_id = sound_id
	play_ambient(get_stream(sound_id), fade_in)


func play_ambient_secondary_id(sound_id: StringName, fade_in: bool = true) -> void:
	_secondary_ambient_id = sound_id
	if sound_id == &"":
		stop_ambient_secondary()
		return
	_play_on_ambient_player(
		ambient_secondary_player,
		get_stream(sound_id),
		ambient_secondary_volume_db,
		fade_in
	)


func stop_ambient() -> void:
	ambient_player.stop()
	_primary_ambient_id = &""


func stop_ambient_secondary() -> void:
	ambient_secondary_player.stop()
	_secondary_ambient_id = &""


func stop_all_ambient() -> void:
	stop_ambient()
	stop_ambient_secondary()


func _play_on_ambient_player(
	player: AudioStreamPlayer,
	stream: AudioStream,
	target_db: float,
	fade_in: bool
) -> void:
	if stream == null or player == null:
		return
	if player.stream == stream and player.playing:
		return
	player.stream = stream
	player.volume_db = target_db
	player.play()
	if fade_in:
		player.volume_db = -40.0
		var tween := create_tween()
		tween.tween_property(player, "volume_db", target_db, 1.2)


func play_sfx(stream: AudioStream, volume_offset_db: float = 0.0) -> void:
	if stream == null or sfx_players.is_empty():
		return
	var player := sfx_players[_sfx_index]
	_sfx_index = (_sfx_index + 1) % sfx_players.size()
	player.stream = stream
	player.volume_db = sfx_volume_db + volume_offset_db
	player.play()


func play_sfx_id(sound_id: StringName, volume_offset_db: float = 0.0) -> void:
	play_sfx(get_stream(sound_id), volume_offset_db)


func get_stream(sound_id: StringName) -> AudioStream:
	return _library.get(sound_id) as AudioStream


func has_sound(sound_id: StringName) -> bool:
	return _library.has(sound_id)


func set_music_volume(linear_value: float) -> void:
	music_volume_db = linear_to_db(clampf(linear_value, 0.0001, 1.0))
	if music_player.playing:
		music_player.volume_db = music_volume_db


func set_sfx_volume(linear_value: float) -> void:
	sfx_volume_db = linear_to_db(clampf(linear_value, 0.0001, 1.0))


func set_ambient_volume(linear_value: float) -> void:
	ambient_volume_db = linear_to_db(clampf(linear_value, 0.0001, 1.0))
	if ambient_player.playing:
		ambient_player.volume_db = ambient_volume_db


func play_ui_click() -> void:
	if _ui_click_cooldown > 0.0:
		return
	_ui_click_cooldown = 0.05
	play_sfx_id(&"ui_click")


func _on_damage_dealt(target: Node, info: DamageInfo) -> void:
	if info == null or info.amount <= 0 or target == null:
		return
	if target.is_in_group("player"):
		play_sfx_id(&"player_hit")
	elif target.is_in_group("enemy"):
		play_sfx_id(&"enemy_hit")
	else:
		play_sfx_id(&"hit")


func _on_enemy_died(_enemy: Node, _enemy_id: StringName) -> void:
	play_sfx_id(&"enemy_death")


func _on_player_died() -> void:
	play_sfx_id(&"player_death")


func _on_player_leveled_up(_new_level: int) -> void:
	play_sfx_id(&"ui_level_up")


func _on_boss_encounter_started(_boss_id: StringName) -> void:
	_boss_music_active = true
	stop_all_ambient()
	play_sfx_id(&"boss_intro")
	play_music_id(&"boss_theme", true)


func _on_boss_defeated(_boss_id: StringName) -> void:
	play_sfx_id(&"boss_defeat")
	if not _boss_music_active:
		return
	_boss_music_active = false
	stop_music()
	_apply_area_audio(_current_area)


func _on_area_entered(area_id: StringName) -> void:
	_current_area = area_id
	if _boss_music_active:
		return
	_apply_area_audio(area_id)


func _apply_area_audio(area_id: StringName) -> void:
	var mapping: Dictionary = AudioCatalog.REGION_AMBIENCE.get(area_id, {})
	if mapping.is_empty():
		stop_all_ambient()
		return
	var primary: StringName = mapping.get("primary", &"") as StringName
	var secondary: StringName = mapping.get("secondary", &"") as StringName
	if primary != &"":
		play_ambient_id(primary, true)
	else:
		stop_ambient()
	if secondary != &"":
		play_ambient_secondary_id(secondary, true)
	else:
		stop_ambient_secondary()


func _on_shop_requested(_shop_data: ShopData) -> void:
	play_sfx_id(&"merchant_open")


func _on_inventory_opened() -> void:
	play_sfx_id(&"ui_inventory_open")


func _on_inventory_closed() -> void:
	play_sfx_id(&"ui_inventory_close")


func _on_quest_completed(_quest_id: StringName) -> void:
	play_sfx_id(&"ui_quest_complete")


func _on_node_added(node: Node) -> void:
	_try_hook_button(node)


func _hook_existing_buttons() -> void:
	_hook_buttons_recursive(get_tree().root)


func _hook_buttons_recursive(node: Node) -> void:
	_try_hook_button(node)
	for child in node.get_children():
		_hook_buttons_recursive(child)


func _try_hook_button(node: Node) -> void:
	if node is BaseButton:
		var button := node as BaseButton
		if not button.pressed.is_connected(_on_ui_button_pressed):
			button.pressed.connect(_on_ui_button_pressed)


func _on_ui_button_pressed() -> void:
	play_ui_click()
