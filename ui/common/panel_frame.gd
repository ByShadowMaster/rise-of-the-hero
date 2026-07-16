class_name PanelFrame
extends Control
## Reusable modal chrome: dimmer, title, gold, close, content host.

signal close_requested

@export var title: String = "Panel"
@export var show_gold: bool = true
@export var show_dimmer: bool = true

@onready var dimmer: ColorRect = %Dimmer
@onready var panel: PanelContainer = %Panel
@onready var title_label: Label = %TitleLabel
@onready var gold_counter: GoldCounterView = %GoldCounter
@onready var close_button: Button = %CloseButton
@onready var content_host: VBoxContainer = %ContentHost


func _ready() -> void:
	UiStyle.apply_panel(panel)
	UiStyle.apply_square_button(close_button)
	title_label.add_theme_color_override("font_color", UiStyle.title_color())
	close_button.pressed.connect(func() -> void: close_requested.emit())
	set_title(title)
	set_gold_visible(show_gold)
	dimmer.visible = show_dimmer
	dimmer.mouse_filter = Control.MOUSE_FILTER_STOP if show_dimmer else Control.MOUSE_FILTER_IGNORE


func set_title(text: String) -> void:
	title = text
	if title_label != null:
		title_label.text = text


func set_gold(amount: int) -> void:
	if gold_counter != null:
		gold_counter.set_gold(amount)


func set_gold_visible(value: bool) -> void:
	show_gold = value
	if gold_counter != null:
		gold_counter.visible = value


func set_frame_visible(value: bool) -> void:
	visible = value
	dimmer.visible = value and show_dimmer
