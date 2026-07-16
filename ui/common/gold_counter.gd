class_name GoldCounterView
extends PanelContainer
## Compact gold readout chip for HUD.

@onready var value_label: Label = %ValueLabel
@onready var icon_label: Label = %IconLabel


func _ready() -> void:
	add_theme_stylebox_override("panel", UiStyle.hud_chip_style())
	if icon_label:
		icon_label.add_theme_color_override("font_color", UiStyle.gold_color())
	if value_label:
		value_label.add_theme_color_override("font_color", UiStyle.gold_color())


func set_gold(amount: int) -> void:
	if value_label:
		value_label.text = _format_gold(amount)


func _format_gold(amount: int) -> String:
	if amount >= 1000000:
		return "%.1fM" % (float(amount) / 1000000.0)
	if amount >= 10000:
		return "%dk" % int(round(float(amount) / 1000.0))
	var text := str(amount)
	var result := ""
	var count := 0
	for i in range(text.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			result = "," + result
		result = text[i] + result
		count += 1
	return result
