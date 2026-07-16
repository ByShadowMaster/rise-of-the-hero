class_name GameLogo
extends VBoxContainer
## Brand block for title screens — title, optional subtitle, soft idle motion.

@export var title_text: String = "Rise of the Hero"
@export var subtitle_text: String = "A Fantasy Adventure"
@export var animate_idle: bool = true

@onready var title_label: Label = %TitleLabel
@onready var subtitle_label: Label = %SubtitleLabel
@onready var rule: ColorRect = %Rule


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_label.text = title_text
	subtitle_label.text = subtitle_text
	subtitle_label.visible = not subtitle_text.is_empty()
	_apply_style()
	if animate_idle:
		_start_idle()


func set_texts(title: String, subtitle: String = "") -> void:
	title_text = title
	subtitle_text = subtitle
	if title_label:
		title_label.text = title_text
	if subtitle_label:
		subtitle_label.text = subtitle_text
		subtitle_label.visible = not subtitle_text.is_empty()


func apply_scale_factor(factor: float) -> void:
	var title_size: int = clampi(int(round(42.0 * factor)), 28, 64)
	var sub_size: int = clampi(int(round(14.0 * factor)), 11, 20)
	title_label.add_theme_font_size_override("font_size", title_size)
	subtitle_label.add_theme_font_size_override("font_size", sub_size)
	rule.custom_minimum_size.y = maxf(1.0, 2.0 * factor)


func _apply_style() -> void:
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title_label.add_theme_color_override("font_color", Color(0.96, 0.9, 0.72, 1.0))
	subtitle_label.add_theme_color_override("font_color", Color(0.7, 0.66, 0.55, 1.0))
	title_label.add_theme_font_size_override("font_size", 42)
	subtitle_label.add_theme_font_size_override("font_size", 14)
	rule.color = Color(0.78, 0.62, 0.3, 0.85)


func _start_idle() -> void:
	modulate.a = 0.0
	var intro := create_tween()
	intro.tween_property(self, "modulate:a", 1.0, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var pulse := create_tween()
	pulse.set_loops()
	pulse.tween_property(title_label, "modulate", Color(1.05, 1.02, 0.95, 1.0), 2.4).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(title_label, "modulate", Color.WHITE, 2.4).set_trans(Tween.TRANS_SINE)
