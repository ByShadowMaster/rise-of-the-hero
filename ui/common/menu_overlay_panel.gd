class_name MenuOverlayShell
extends Control
## Reusable dimmed overlay shell with title and close/back affordance.

signal closed

@export var title_text: String = "Panel"
@export var close_action_enabled: bool = true

@onready var dimmer: ColorRect = %Dimmer
@onready var panel: PanelContainer = %Panel
@onready var title_label: Label = %TitleLabel
@onready var body: MarginContainer = %Body
@onready var back_button: Button = %BackButton


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	title_label.text = title_text
	_style_panel()
	back_button.pressed.connect(close)
	set_process_unhandled_input(false)


func open() -> void:
	title_label.text = title_text
	visible = true
	set_process_unhandled_input(true)
	modulate.a = 0.0
	panel.scale = Vector2(0.96, 0.96)
	await get_tree().process_frame
	panel.pivot_offset = panel.size * 0.5
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "modulate:a", 1.0, 0.2)
	tween.tween_property(panel, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await get_tree().process_frame
	if back_button:
		back_button.grab_focus()


func close() -> void:
	set_process_unhandled_input(false)
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.15)
	await tween.finished
	visible = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not close_action_enabled:
		return
	if event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func get_body() -> MarginContainer:
	return body


func _style_panel() -> void:
	UiStyle.apply_panel(panel)
	title_label.add_theme_color_override("font_color", UiStyle.title_color())
	title_label.add_theme_font_size_override("font_size", 24)
	UiStyle.apply_button(back_button)
