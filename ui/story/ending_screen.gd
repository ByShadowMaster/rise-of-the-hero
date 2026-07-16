extends CanvasLayer
## Final victory screen after Demon King defeat. Stats summary + return to menu.

@onready var root: Control = %Root
@onready var fade: ColorRect = %Fade
@onready var panel: PanelContainer = %Panel
@onready var art_panel: PanelContainer = %ArtPanel
@onready var art_label: Label = %ArtLabel
@onready var art_texture: TextureRect = %ArtTexture
@onready var title_label: Label = %TitleLabel
@onready var subtitle_label: Label = %SubtitleLabel
@onready var epilogue_label: Label = %EpilogueLabel
@onready var playtime_value: Label = %PlaytimeValue
@onready var level_value: Label = %LevelValue
@onready var bosses_value: Label = %BossesValue
@onready var quests_value: Label = %QuestsValue
@onready var menu_button: Button = %MenuButton
@onready var playtime_label: Label = $"Root/Center/Panel/Margin/VBox/StatsBox/PlaytimeRow/PlaytimeLabel"
@onready var level_label: Label = $"Root/Center/Panel/Margin/VBox/StatsBox/LevelRow/LevelLabel"
@onready var bosses_label: Label = $"Root/Center/Panel/Margin/VBox/StatsBox/BossesRow/BossesLabel"
@onready var quests_label: Label = $"Root/Center/Panel/Margin/VBox/StatsBox/QuestsRow/QuestsLabel"

var _is_open: bool = false
var _busy: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 90
	root.visible = false
	fade.modulate.a = 0.0
	_style()
	menu_button.pressed.connect(_on_main_menu_pressed)
	EventBus.story_ending_requested.connect(show_ending)
	UiStyle.apply_button(menu_button)


func _style() -> void:
	UiStyle.apply_panel(panel)
	UiStyle.apply_inset_panel(art_panel)

	title_label.add_theme_color_override("font_color", Color(0.95, 0.86, 0.55, 1.0))
	subtitle_label.add_theme_color_override("font_color", UiStyle.gold_color())
	epilogue_label.add_theme_color_override("font_color", UiStyle.body_color())
	art_label.add_theme_color_override("font_color", UiStyle.muted_color())
	for value in [playtime_value, level_value, bosses_value, quests_value]:
		value.add_theme_color_override("font_color", UiStyle.title_color())


func show_ending() -> void:
	if _is_open:
		return
	_populate_stats()
	_open_with_fade()


func _populate_stats() -> void:
	title_label.text = tr("VICTORY_TITLE")
	subtitle_label.text = tr("VICTORY_SUBTITLE")
	epilogue_label.text = tr("VICTORY_EPILOGUE")
	art_label.text = tr("VICTORY_ART")
	playtime_label.text = tr("VICTORY_PLAYTIME")
	level_label.text = tr("VICTORY_LEVEL")
	bosses_label.text = tr("VICTORY_BOSSES")
	quests_label.text = tr("VICTORY_QUESTS")
	menu_button.text = tr("VICTORY_MENU")
	_try_load_ending_art()

	playtime_value.text = SaveManager.format_playtime()
	level_value.text = str(_get_player_level())
	bosses_value.text = str(GameManager.defeated_boss_ids.size())
	quests_value.text = str(QuestManager.completed_quest_ids.size())


func _try_load_ending_art() -> void:
	const ART_PATH := "res://assets/ui/ending/ending_art.png"
	if not ResourceLoader.exists(ART_PATH):
		if art_texture:
			art_texture.visible = false
		if art_label:
			art_label.visible = true
		return
	var tex := load(ART_PATH) as Texture2D
	if tex == null or art_texture == null:
		return
	art_texture.texture = tex
	art_texture.visible = true
	if art_label:
		art_label.visible = false


func _get_player_level() -> int:
	var tree := get_tree()
	if tree == null:
		return 1
	var player := tree.get_first_node_in_group("player")
	if player != null and "stats" in player and player.stats != null:
		return int(player.stats.level)
	return 1


func _open_with_fade() -> void:
	_is_open = true
	_busy = true
	root.visible = true
	GameManager.current_state = GameManager.GameState.CUTSCENE
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	WorldEventManager.set_enabled(false)
	get_tree().paused = false

	fade.modulate.a = 0.0
	panel.modulate.a = 0.0
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(fade, "modulate:a", 1.0, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_property(panel, "modulate:a", 1.0, 0.55).set_delay(0.45)
	tween.chain().tween_callback(func() -> void:
		_busy = false
		if menu_button:
			menu_button.grab_focus()
	)


func _on_main_menu_pressed() -> void:
	if not _is_open or _busy:
		return
	_busy = true
	var tween := create_tween()
	tween.tween_property(panel, "modulate:a", 0.0, 0.25)
	tween.tween_property(fade, "modulate:a", 1.0, 0.35)
	tween.tween_callback(func() -> void:
		_is_open = false
		root.visible = false
		_busy = false
		GameManager.return_to_main_menu()
	)


func _unhandled_input(event: InputEvent) -> void:
	if not _is_open or _busy:
		return
	if event.is_action_pressed("ui_accept"):
		_on_main_menu_pressed()
		get_viewport().set_input_as_handled()
