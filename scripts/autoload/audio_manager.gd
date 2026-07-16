extends Node
## Central audio router. Paths live in AudioCatalog — swap WAV files in place to replace assets.

const SFX_POOL_SIZE: int = 12
const UI_POOL_SIZE: int = 4

const BUS_MASTER := &"Master"
const BUS_MUSIC := &"Music"
const BUS_SFX := &"SFX"
const BUS_AMBIENT := &"Ambient"
const BUS_UI := &"UI"

var music_player: AudioStreamPlayer
var ambient_player: AudioStreamPlayer
var ambient_secondary_player: AudioStreamPlayer
var sfx_players: Array[AudioStreamPlayer] = []
var ui_players: Array[AudioStreamPlayer] = []
var _sfx_index: int = 0
var _ui_index: int = 0
var _preview_player: AudioStreamPlayer
var _preview_stop_timer: Variant = null

## Linear caches (0–1) mirroring SettingsManager / bus levels.
var master_volume_linear: float = 1.0
var music_volume_linear: float = 1.0
var sfx_volume_linear: float = 1.0
var ambient_volume_linear: float = 0.7
var ui_volume_linear: float = 1.0

## Kept for relative fade targets (buses hold user volume).
var music_volume_db: float = 0.0
var sfx_volume_db: float = 0.0
var ambient_volume_db: float = 0.0
var ambient_secondary_volume_db: float = -4.0

var _library: Dictionary = {}
## sound_id -> Array[AudioStream] for random variant picks
var _variant_library: Dictionary = {}
var _current_area: StringName = &""
var _boss_music_active: bool = false
var _ui_click_cooldown: float = 0.0
var _primary_ambient_id: StringName = &""
var _secondary_ambient_id: StringName = &""
var _weather_audio: StringName = &"clear"
var _boss_victory_active: bool = false
var _boss_victory_timer: Variant = null


func _ready() -> void:
	music_player = _make_player("MusicPlayer", BUS_MUSIC)
	ambient_player = _make_player("AmbientPlayer", BUS_AMBIENT)
	ambient_secondary_player = _make_player("AmbientSecondaryPlayer", BUS_AMBIENT)
	_preview_player = _make_player("PreviewPlayer", BUS_SFX)
	for i in SFX_POOL_SIZE:
		sfx_players.append(_make_player("SFXPlayer_%d" % i, BUS_SFX))
	for i in UI_POOL_SIZE:
		ui_players.append(_make_player("UIPlayer_%d" % i, BUS_UI))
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
	_variant_library.clear()
	for sound_id in AudioCatalog.all_ids():
		var paths := AudioCatalog.variant_paths(sound_id)
		if paths.is_empty():
			continue
		var loaded: Array[AudioStream] = []
		for path in paths:
			if not ResourceLoader.exists(path):
				push_warning("AudioManager missing sound: %s (%s)" % [String(sound_id), path])
				continue
			var stream := load(path) as AudioStream
			if stream == null:
				push_warning("AudioManager failed to load: %s" % path)
				continue
			loaded.append(_prepare_stream(sound_id, stream))
		if loaded.is_empty():
			continue
		_library[sound_id] = loaded[0]
		if loaded.size() > 1:
			_variant_library[sound_id] = loaded


func reload_library() -> void:
	_load_library()


func register_sound(sound_id: StringName, stream: AudioStream, loop: bool = false) -> void:
	if stream == null or sound_id == &"":
		return
	if loop and stream is AudioStreamWAV:
		var wav := (stream as AudioStreamWAV).duplicate() as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		_library[sound_id] = wav
	elif loop and stream is AudioStreamOggVorbis:
		var ogg := (stream as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
		ogg.loop = true
		_library[sound_id] = ogg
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
	if stream is AudioStreamOggVorbis:
		var ogg := (stream as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
		ogg.loop = true
		return ogg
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
	music_player.volume_db = 0.0
	music_player.play()
	if fade_in:
		music_player.volume_db = -40.0
		var tween := create_tween()
		tween.tween_property(music_player, "volume_db", 0.0, 1.0)


func play_music_id(sound_id: StringName, fade_in: bool = false) -> void:
	play_music(_pick_stream(sound_id), fade_in)


func stop_music() -> void:
	music_player.stop()


func play_ambient(stream: AudioStream, fade_in: bool = true) -> void:
	_play_on_ambient_player(ambient_player, stream, 0.0, fade_in)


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
	player.volume_db = volume_offset_db
	player.play()


func play_sfx_id(sound_id: StringName, volume_offset_db: float = 0.0) -> void:
	if String(sound_id).begins_with("ui_"):
		play_ui_sfx_id(sound_id, volume_offset_db)
		return
	play_sfx(_pick_stream(sound_id), volume_offset_db)


func play_ui_sfx(stream: AudioStream, volume_offset_db: float = 0.0) -> void:
	if stream == null or ui_players.is_empty():
		return
	var player := ui_players[_ui_index]
	_ui_index = (_ui_index + 1) % ui_players.size()
	player.stream = stream
	player.volume_db = volume_offset_db
	player.play()


func play_ui_sfx_id(sound_id: StringName, volume_offset_db: float = 0.0) -> void:
	play_ui_sfx(_pick_stream(sound_id), volume_offset_db)


func get_stream(sound_id: StringName) -> AudioStream:
	return _library.get(sound_id) as AudioStream


func _pick_stream(sound_id: StringName) -> AudioStream:
	if _variant_library.has(sound_id):
		var variants: Array = _variant_library[sound_id]
		if not variants.is_empty():
			return variants[randi() % variants.size()] as AudioStream
	return get_stream(sound_id)


func has_sound(sound_id: StringName) -> bool:
	return _library.has(sound_id)


func set_master_volume(linear_value: float) -> void:
	master_volume_linear = clampf(linear_value, 0.0, 1.0)
	_set_bus_linear(BUS_MASTER, master_volume_linear)


func set_music_volume(linear_value: float) -> void:
	music_volume_linear = clampf(linear_value, 0.0, 1.0)
	music_volume_db = linear_to_db(maxf(music_volume_linear, 0.0001))
	_set_bus_linear(BUS_MUSIC, music_volume_linear)


func set_sfx_volume(linear_value: float) -> void:
	sfx_volume_linear = clampf(linear_value, 0.0, 1.0)
	sfx_volume_db = linear_to_db(maxf(sfx_volume_linear, 0.0001))
	_set_bus_linear(BUS_SFX, sfx_volume_linear)


func set_ambient_volume(linear_value: float) -> void:
	ambient_volume_linear = clampf(linear_value, 0.0, 1.0)
	ambient_volume_db = linear_to_db(maxf(ambient_volume_linear, 0.0001))
	_set_bus_linear(BUS_AMBIENT, ambient_volume_linear)


func set_ui_volume(linear_value: float) -> void:
	ui_volume_linear = clampf(linear_value, 0.0, 1.0)
	_set_bus_linear(BUS_UI, ui_volume_linear)


func get_master_volume() -> float:
	return master_volume_linear


func get_music_volume() -> float:
	return music_volume_linear


func get_sfx_volume() -> float:
	return sfx_volume_linear


func get_ambient_volume() -> float:
	return ambient_volume_linear


func get_ui_volume() -> float:
	return ui_volume_linear


func _set_bus_linear(bus_name: StringName, linear_value: float) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx < 0:
		push_warning("AudioManager missing bus: %s" % String(bus_name))
		return
	var clamped: float = clampf(linear_value, 0.0, 1.0)
	if clamped <= 0.0001:
		AudioServer.set_bus_mute(idx, true)
		AudioServer.set_bus_volume_db(idx, -80.0)
	else:
		AudioServer.set_bus_mute(idx, false)
		AudioServer.set_bus_volume_db(idx, linear_to_db(clamped))


## Play a short sample so settings sliders can be heard in real time.
func preview_audio_category(category: StringName) -> void:
	var bus := BUS_SFX
	var sound_id := &"ui_click"
	match String(category):
		"master":
			bus = BUS_MASTER
			sound_id = &"ui_click"
		"music":
			bus = BUS_MUSIC
			sound_id = &"boss_intro"
		"sfx":
			bus = BUS_SFX
			sound_id = &"sword_swing"
		"ambient":
			bus = BUS_SFX
			sound_id = &"weather_thunder"
		"ui":
			bus = BUS_UI
			sound_id = &"ui_click"
		_:
			pass
	var stream := get_stream(sound_id)
	if stream == null:
		stream = get_stream(&"ui_click")
	if stream == null or _preview_player == null:
		return
	_preview_player.stop()
	_preview_player.bus = bus
	_preview_player.stream = stream
	_preview_player.volume_db = 0.0
	_preview_player.play()
	var tree := get_tree()
	if tree != null:
		var token: int = Time.get_ticks_msec()
		_preview_player.set_meta("preview_token", token)
		var timer := tree.create_timer(1.35)
		_preview_stop_timer = timer
		timer.timeout.connect(_on_preview_timeout.bind(token), CONNECT_ONE_SHOT)


func _on_preview_timeout(token: int) -> void:
	if _preview_player != null and int(_preview_player.get_meta("preview_token", 0)) == token:
		_preview_player.stop()


func play_ui_click() -> void:
	if _ui_click_cooldown > 0.0:
		return
	_ui_click_cooldown = 0.05
	play_ui_sfx_id(&"ui_click")


func _on_damage_dealt(target: Node, info: DamageInfo) -> void:
	if info == null or info.amount <= 0 or target == null:
		return
	if target.is_in_group("player"):
		play_sfx_id(&"player_hit")
	elif target.is_in_group("enemy"):
		play_enemy_hit()
	else:
		play_sfx_id(&"hit")


func _on_enemy_died(_enemy: Node, _enemy_id: StringName) -> void:
	play_enemy_death()


func _on_player_died() -> void:
	play_player_death()


func _on_player_leveled_up(_new_level: int) -> void:
	play_sfx_id(&"ui_level_up")


func _on_boss_encounter_started(_boss_id: StringName) -> void:
	_boss_music_active = true
	_boss_victory_active = false
	_cancel_boss_victory_timer()
	stop_all_ambient()
	stop_music()
	# Intro stinger, then combat bed.
	play_sfx_id(&"boss_intro")
	play_music_id(&"boss_combat_music", true)


func _on_boss_defeated(_boss_id: StringName) -> void:
	play_sfx_id(&"boss_defeat")
	if not _boss_music_active and not _boss_victory_active:
		return
	_boss_music_active = false
	_boss_victory_active = true
	stop_music()
	play_music_id(&"boss_victory_music", true)
	_cancel_boss_victory_timer()
	var tree := get_tree()
	if tree != null:
		_boss_victory_timer = tree.create_timer(6.0)
		_boss_victory_timer.timeout.connect(_on_boss_victory_finished, CONNECT_ONE_SHOT)


func _on_boss_victory_finished() -> void:
	if not _boss_victory_active:
		return
	_boss_victory_active = false
	_boss_victory_timer = null
	stop_music()
	_refresh_ambient_mix(true)


func _cancel_boss_victory_timer() -> void:
	# SceneTreeTimer cannot be stopped; clear handle and ignore late callbacks via flag.
	_boss_victory_timer = null


## Convenience wrappers so gameplay code can call semantic audio events.
func play_player_footstep() -> void:
	play_sfx_id(&"player_footstep")


func play_player_jump() -> void:
	play_sfx_id(&"player_jump")


func play_player_attack() -> void:
	play_sfx_id(&"player_attack")


func play_player_dodge() -> void:
	play_sfx_id(&"player_dodge")


func play_player_death() -> void:
	play_sfx_id(&"player_death")


func play_enemy_aggro() -> void:
	play_sfx_id(&"enemy_aggro")


func play_enemy_attack() -> void:
	play_sfx_id(&"enemy_attack")


func play_enemy_hit() -> void:
	play_sfx_id(&"enemy_hit")


func play_enemy_death() -> void:
	play_sfx_id(&"enemy_death")


func _on_area_entered(area_id: StringName) -> void:
	_current_area = area_id
	if _boss_music_active or _boss_victory_active:
		return
	_refresh_ambient_mix(true)


func set_weather_audio(weather_name: StringName) -> void:
	_weather_audio = weather_name
	if _boss_music_active or _boss_victory_active:
		return
	_refresh_ambient_mix(true)


func _refresh_ambient_mix(fade_in: bool = true) -> void:
	if _boss_music_active or _boss_victory_active:
		return
	var mapping: Dictionary = AudioCatalog.REGION_AMBIENCE.get(_current_area, {})
	var primary: StringName = mapping.get("primary", &"") as StringName
	var secondary: StringName = mapping.get("secondary", &"") as StringName
	# Weather beds require an ambient pack; Kenney packs only supply thunder one-shots.
	match String(_weather_audio):
		"rain", "storm", "fog":
			pass
		_:
			ambient_secondary_volume_db = -10.0
	if primary != &"" and has_sound(primary):
		if _primary_ambient_id != primary or not ambient_player.playing:
			play_ambient_id(primary, fade_in)
	else:
		stop_ambient()
	if secondary != &"" and has_sound(secondary):
		if _secondary_ambient_id != secondary or not ambient_secondary_player.playing:
			play_ambient_secondary_id(secondary, fade_in)
	else:
		stop_ambient_secondary()


func _apply_area_audio(area_id: StringName) -> void:
	_current_area = area_id
	_refresh_ambient_mix(true)


func _on_shop_requested(_shop_data: ShopData) -> void:
	play_sfx_id(&"merchant_open")


func _on_inventory_opened() -> void:
	play_sfx_id(&"ui_inventory")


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
