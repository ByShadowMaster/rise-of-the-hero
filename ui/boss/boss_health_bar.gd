extends CanvasLayer
## Boss health bar shown during encounters.

@onready var root_control: Control = %Root
@onready var panel: PanelContainer = $Root/Panel
@onready var title_label: Label = %TitleLabel
@onready var health_bar: ProgressBar = %HealthBar
@onready var health_label: Label = %HealthLabel


func _ready() -> void:
	root_control.visible = false
	UiStyle.apply_panel(panel)
	health_bar.show_percentage = false
	health_bar.add_theme_stylebox_override("background", UiStyle.bar_bg())
	health_bar.add_theme_stylebox_override("fill", UiStyle.bar_fill(Color(0.72, 0.18, 0.14, 1.0)))
	title_label.add_theme_color_override("font_color", UiStyle.title_color())
	health_label.add_theme_color_override("font_color", UiStyle.muted_color())
	EventBus.boss_encounter_started.connect(_on_encounter_started)
	EventBus.boss_health_changed.connect(_on_health_changed)
	EventBus.boss_defeated.connect(_on_defeated)


func _on_encounter_started(_boss_id: StringName) -> void:
	root_control.visible = true


func _on_health_changed(current: int, maximum: int, title: String) -> void:
	title_label.text = title
	health_bar.max_value = maximum
	health_bar.value = current
	health_label.text = "%d / %d" % [current, maximum]
	root_control.visible = true


func _on_defeated(_boss_id: StringName) -> void:
	root_control.visible = false
