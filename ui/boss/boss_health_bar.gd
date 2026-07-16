extends CanvasLayer
## Ultrawide-safe boss health bar with slam-in intro.

const MAX_BAR_WIDTH: float = 640.0
const WIDTH_RATIO: float = 0.42

@onready var root_control: Control = %Root
@onready var panel: PanelContainer = %Panel
@onready var title_label: Label = %TitleLabel
@onready var health_bar: ProgressBar = %HealthBar
@onready var health_label: Label = %HealthLabel

var _intro_playing: bool = false


func _ready() -> void:
	root_control.visible = false
	panel.add_theme_stylebox_override("panel", UiStyle.boss_bar_style())
	health_bar.show_percentage = false
	health_bar.add_theme_stylebox_override("background", UiStyle.bar_bg())
	health_bar.add_theme_stylebox_override("fill", UiStyle.bar_fill(Color(0.78, 0.16, 0.14, 1.0)))
	title_label.add_theme_color_override("font_color", UiStyle.title_color())
	health_label.add_theme_color_override("font_color", UiStyle.muted_color())
	root_control.resized.connect(_apply_layout)
	call_deferred("_apply_layout")
	EventBus.boss_encounter_started.connect(_on_encounter_started)
	EventBus.boss_health_changed.connect(_on_health_changed)
	EventBus.boss_defeated.connect(_on_defeated)


func _apply_layout() -> void:
	if root_control == null or panel == null:
		return
	var viewport_w: float = root_control.size.x
	if viewport_w < 32.0:
		return
	var bar_w: float = minf(MAX_BAR_WIDTH, viewport_w * WIDTH_RATIO)
	bar_w = maxf(320.0, bar_w)
	var half: float = bar_w * 0.5
	panel.offset_left = -half
	panel.offset_right = half
	panel.offset_top = 18.0
	panel.offset_bottom = 96.0


func _on_encounter_started(boss_id: StringName) -> void:
	_play_intro(boss_id)


func _on_health_changed(current: int, maximum: int, title: String) -> void:
	title_label.text = title
	health_bar.max_value = maximum
	health_bar.value = current
	health_label.text = "%d / %d" % [current, maximum]
	if not _intro_playing:
		root_control.visible = true


func _on_defeated(_boss_id: StringName) -> void:
	_intro_playing = false
	root_control.visible = false


func _play_intro(boss_id: StringName) -> void:
	_intro_playing = true
	root_control.visible = true
	title_label.text = _title_for(boss_id)
	_apply_layout()
	panel.modulate.a = 0.0
	panel.scale = Vector2(0.82, 0.82)
	await get_tree().process_frame
	panel.pivot_offset = panel.size * 0.5
	var tween := create_tween()
	tween.tween_property(panel, "modulate:a", 1.0, 0.28)
	tween.parallel().tween_property(panel, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.08)
	tween.tween_callback(func() -> void:
		_intro_playing = false
	)


func _title_for(boss_id: StringName) -> String:
	match String(boss_id):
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
			return title_label.text if not title_label.text.is_empty() else "Boss"
