class_name UiStyle
extends RefCounted
## Shared StyleBox / color helpers for Control-only RPG UI.


static func panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.08, 0.07, 0.94)
	style.border_color = Color(0.42, 0.34, 0.22, 1.0)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.content_margin_left = 14.0
	style.content_margin_top = 12.0
	style.content_margin_right = 14.0
	style.content_margin_bottom = 12.0
	return style


static func slot_style(selected: bool = false, rarity: ItemData.ItemRarity = ItemData.ItemRarity.COMMON) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.14, 0.12, 0.1, 0.95)
	var rarity_border := ItemData.rarity_color(rarity)
	if selected:
		style.border_color = Color(0.95, 0.85, 0.45, 1.0)
		style.set_border_width_all(2)
	else:
		style.border_color = rarity_border if rarity != ItemData.ItemRarity.COMMON else Color(0.35, 0.3, 0.24, 1.0)
		style.set_border_width_all(2 if rarity != ItemData.ItemRarity.COMMON else 1)
	style.set_corner_radius_all(4)
	return style


static func bar_bg() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.1, 0.09, 1.0)
	style.set_corner_radius_all(3)
	return style


static func bar_fill(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(3)
	return style


static func button_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.22, 0.18, 0.14, 1.0)
	style.border_color = Color(0.5, 0.4, 0.28, 1.0)
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = 10.0
	style.content_margin_top = 6.0
	style.content_margin_right = 10.0
	style.content_margin_bottom = 6.0
	return style


static func apply_panel(panel: PanelContainer) -> void:
	if panel == null:
		return
	panel.add_theme_stylebox_override("panel", panel_style())


static func apply_button(button: Button) -> void:
	if button == null:
		return
	button.add_theme_stylebox_override("normal", button_style())
	var hover := button_style()
	hover.bg_color = Color(0.3, 0.24, 0.18, 1.0)
	button.add_theme_stylebox_override("hover", hover)
	var pressed := button_style()
	pressed.bg_color = Color(0.18, 0.14, 0.1, 1.0)
	button.add_theme_stylebox_override("pressed", pressed)


static func title_color() -> Color:
	return Color(0.92, 0.86, 0.72, 1.0)


static func body_color() -> Color:
	return Color(0.85, 0.8, 0.72, 1.0)


static func muted_color() -> Color:
	return Color(0.65, 0.6, 0.52, 1.0)


static func gold_color() -> Color:
	return Color(0.95, 0.82, 0.35, 1.0)


static func hp_color(ratio: float) -> Color:
	return Color(0.75, 0.15, 0.15, 1.0) if ratio <= 0.3 else Color(0.22, 0.68, 0.28, 1.0)


static func xp_color() -> Color:
	return Color(0.35, 0.45, 0.85, 1.0)
