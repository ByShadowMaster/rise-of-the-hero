class_name GoldCounterView
extends HBoxContainer
## Compact gold readout.

@onready var value_label: Label = %ValueLabel


func _ready() -> void:
	value_label.add_theme_color_override("font_color", UiStyle.gold_color())


func set_gold(amount: int) -> void:
	value_label.text = str(amount)
