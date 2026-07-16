class_name StatBarView
extends VBoxContainer
## Compact labeled progress bar for HUD vitals (HP / XP).

@export var bar_height: float = 14.0
@export var fill_color: Color = Color(0.72, 0.18, 0.2, 1.0)
@export var show_title: bool = true

@onready var title_label: Label = %TitleLabel
@onready var value_label: Label = %ValueLabel
@onready var header: HBoxContainer = %Header
@onready var bar: ProgressBar = %Bar


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.custom_minimum_size = Vector2(0, bar_height)
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", UiStyle.bar_bg())
	_set_fill(fill_color)
	title_label.add_theme_color_override("font_color", UiStyle.muted_color())
	value_label.add_theme_color_override("font_color", UiStyle.body_color())
	header.visible = show_title
	title_label.visible = show_title


func set_title(text: String) -> void:
	title_label.text = text


func set_compact(compact: bool) -> void:
	show_title = not compact
	if header:
		header.visible = show_title
	if title_label:
		title_label.visible = show_title


func set_bar_height(height: float) -> void:
	bar_height = height
	if bar:
		bar.custom_minimum_size = Vector2(0, bar_height)


func set_values(current: float, maximum: float, value_text: String = "") -> void:
	bar.max_value = maxf(1.0, maximum)
	bar.value = current
	value_label.text = value_text if not value_text.is_empty() else "%d / %d" % [int(current), int(maximum)]


func set_fill_color(color: Color) -> void:
	fill_color = color
	_set_fill(color)


func _set_fill(color: Color) -> void:
	if bar != null:
		bar.add_theme_stylebox_override("fill", UiStyle.bar_fill(color))
