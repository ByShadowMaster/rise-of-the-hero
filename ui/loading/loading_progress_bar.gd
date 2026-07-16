class_name LoadingProgressBarView
extends VBoxContainer
## Reusable loading progress row: bar + percent label.

signal value_changed(ratio: float)

@onready var bar: ProgressBar = %Bar
@onready var percent_label: Label = %PercentLabel
@onready var status_label: Label = %StatusLabel


func _ready() -> void:
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.value = 0.0
	bar.show_percentage = false
	_style()
	set_progress(0.0, "Preparing...")


func set_progress(ratio: float, status: String = "") -> void:
	var clamped: float = clampf(ratio, 0.0, 1.0)
	bar.value = clamped * 100.0
	percent_label.text = "%d%%" % int(round(clamped * 100.0))
	if not status.is_empty():
		status_label.text = status
	value_changed.emit(clamped)


func set_fill_color(color: Color) -> void:
	bar.add_theme_stylebox_override("fill", UiStyle.bar_fill(color))


func _style() -> void:
	bar.custom_minimum_size = Vector2(0, 18)
	bar.add_theme_stylebox_override("background", UiStyle.bar_bg())
	bar.add_theme_stylebox_override("fill", UiStyle.bar_fill(Color(0.78, 0.62, 0.3, 1.0)))
	percent_label.add_theme_color_override("font_color", UiStyle.gold_color())
	status_label.add_theme_color_override("font_color", UiStyle.muted_color())
	percent_label.add_theme_font_size_override("font_size", 16)
	status_label.add_theme_font_size_override("font_size", 13)
