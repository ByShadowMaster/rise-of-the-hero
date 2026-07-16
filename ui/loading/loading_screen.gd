extends Control
## Full-screen loading presentation: art, tips, progress, animated logo.

const TipsCatalog := preload("res://scripts/ui/loading_tips_catalog.gd")
const ArtCatalog := preload("res://scripts/ui/loading_area_art_catalog.gd")
const ProgressBarScene := preload("res://ui/loading/loading_progress_bar.tscn")
const LogoScene := preload("res://ui/common/game_logo.tscn")

@onready var art_frame: PanelContainer = %ArtFrame
@onready var art_texture: TextureRect = %ArtTexture
@onready var art_placeholder: ColorRect = %ArtPlaceholder
@onready var art_title: Label = %ArtTitle
@onready var tip_label: Label = %TipLabel
@onready var tip_header: Label = %TipHeader
@onready var logo_slot: Control = %LogoSlot
@onready var progress_slot: VBoxContainer = %ProgressSlot

var _progress: Node
var _logo: Control
var _tip_timer: float = 0.0
var _tip_interval: float = 4.0
var _area_id: StringName = &"game"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	_style_chrome()
	_spawn_logo()
	_spawn_progress()
	set_context(&"game")
	set_progress(0.0, "Preparing...")


func set_context(area_id: StringName, override_title: String = "") -> void:
	_area_id = area_id
	var title: String = override_title if not override_title.is_empty() else ArtCatalog.title_for(area_id)
	var accent: Color = ArtCatalog.accent_for(area_id)
	art_title.text = title
	art_placeholder.color = accent.darkened(0.45)
	art_title.add_theme_color_override("font_color", accent.lightened(0.35))
	if _progress and _progress.has_method("set_fill_color"):
		_progress.call("set_fill_color", accent.lightened(0.1))
	_apply_artwork(area_id)
	refresh_tip()


func set_progress(ratio: float, status: String = "") -> void:
	if _progress and _progress.has_method("set_progress"):
		_progress.call("set_progress", ratio, status)


func refresh_tip() -> void:
	if SettingsManager and not SettingsManager.show_loading_tips:
		tip_header.visible = false
		tip_label.visible = false
		return
	tip_header.visible = true
	tip_label.visible = true
	tip_label.text = TipsCatalog.random_tip()
	_tip_timer = 0.0


func _process(delta: float) -> void:
	if not visible:
		return
	if SettingsManager and not SettingsManager.show_loading_tips:
		return
	_tip_timer += delta
	if _tip_timer >= _tip_interval:
		refresh_tip()


func _spawn_logo() -> void:
	_logo = LogoScene.instantiate()
	_logo.set("title_text", "Rise of the Hero")
	_logo.set("subtitle_text", "Loading")
	_logo.set("animate_idle", true)
	logo_slot.add_child(_logo)
	if _logo.has_method("apply_scale_factor"):
		_logo.call("apply_scale_factor", 0.72)
	# Center logo text for loading presentation.
	if _logo.has_node("%TitleLabel"):
		(_logo.get_node("%TitleLabel") as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _logo.has_node("%SubtitleLabel"):
		(_logo.get_node("%SubtitleLabel") as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _logo.has_node("%Rule"):
		var rule := _logo.get_node("%Rule") as ColorRect
		rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER


func _spawn_progress() -> void:
	_progress = ProgressBarScene.instantiate()
	progress_slot.add_child(_progress)


func _apply_artwork(area_id: StringName) -> void:
	var texture: Texture2D = ArtCatalog.resolve_texture(area_id)
	if texture != null:
		art_texture.texture = texture
		art_texture.visible = true
		art_placeholder.visible = false
	else:
		art_texture.texture = null
		art_texture.visible = false
		art_placeholder.visible = true


func _style_chrome() -> void:
	art_frame.add_theme_stylebox_override("panel", UiStyle.panel_style())
	tip_header.add_theme_color_override("font_color", UiStyle.gold_color())
	tip_header.add_theme_font_size_override("font_size", 12)
	tip_label.add_theme_color_override("font_color", UiStyle.body_color())
	tip_label.add_theme_font_size_override("font_size", 16)
	art_title.add_theme_font_size_override("font_size", 22)
