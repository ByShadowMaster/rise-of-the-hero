class_name UiStyle
extends RefCounted
## Shared Kenney UI Pack RPG Expansion styles for menus, HUD, and panels.

const UI_ROOT := "res://assets/kenney_ui-pack-rpg-expansion/PNG/"

const _PATCH_PANEL := 14.0
const _PATCH_INSET := 12.0
const _PATCH_BUTTON := 16.0
const _PATCH_SQUARE := 10.0


static func _texture(file_name: String) -> Texture2D:
	var path := UI_ROOT + file_name
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


static func _stylebox_texture(
	file_name: String,
	patch: float,
	margin_h: float,
	margin_v: float
) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	var tex := _texture(file_name)
	if tex != null:
		style.texture = tex
	style.texture_margin_left = patch
	style.texture_margin_top = patch
	style.texture_margin_right = patch
	style.texture_margin_bottom = patch
	style.content_margin_left = margin_h
	style.content_margin_top = margin_v
	style.content_margin_right = margin_h
	style.content_margin_bottom = margin_v
	return style


static func _flat_fallback(bg: Color, border: Color, radius: int = 4) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 12.0
	style.content_margin_top = 10.0
	style.content_margin_right = 12.0
	style.content_margin_bottom = 10.0
	return style


static func panel_style() -> StyleBox:
	var style := _stylebox_texture("panel_brown.png", _PATCH_PANEL, 18.0, 16.0)
	if style.texture == null:
		return _flat_fallback(Color(0.09, 0.08, 0.07, 0.94), Color(0.42, 0.34, 0.22, 1.0), 6)
	return style


static func panel_light_style() -> StyleBox:
	var style := _stylebox_texture("panel_beige.png", _PATCH_PANEL, 18.0, 16.0)
	if style.texture == null:
		return panel_style()
	return style


static func inventory_panel_style() -> StyleBox:
	var style := _stylebox_texture("panelInset_brown.png", _PATCH_INSET, 12.0, 10.0)
	if style.texture == null:
		return _flat_fallback(Color(0.05, 0.045, 0.04, 0.55), Color(1.0, 1.0, 1.0, 0.07), 4)
	return style


static func tooltip_style() -> StyleBox:
	var style := _stylebox_texture("panelInset_beige.png", _PATCH_INSET, 12.0, 10.0)
	if style.texture == null:
		return _flat_fallback(Color(0.05, 0.045, 0.04, 0.96), Color(0.62, 0.52, 0.32, 0.75), 4)
	return style


static func hud_panel_style() -> StyleBox:
	var style := _stylebox_texture("panelInset_beigeLight.png", _PATCH_INSET, 12.0, 8.0)
	if style.texture == null:
		return _flat_fallback(Color(0.035, 0.035, 0.04, 0.55), Color(1.0, 1.0, 1.0, 0.08), 4)
	return style


static func hud_chip_style() -> StyleBox:
	var style := _stylebox_texture("buttonSquare_beige.png", _PATCH_SQUARE, 10.0, 6.0)
	if style.texture == null:
		return _flat_fallback(Color(0.04, 0.04, 0.05, 0.62), Color(0.72, 0.62, 0.38, 0.35), 3)
	return style


static func boss_bar_style() -> StyleBox:
	var style := _stylebox_texture("panel_brown.png", _PATCH_PANEL, 14.0, 8.0)
	if style.texture == null:
		return _flat_fallback(Color(0.03, 0.02, 0.02, 0.72), Color(0.78, 0.22, 0.18, 0.55), 2)
	return style


static func slot_style(selected: bool = false, rarity: ItemData.ItemRarity = ItemData.ItemRarity.COMMON) -> StyleBox:
	## Slots stay flat so rarity borders can change dynamically.
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.1, 0.08, 0.92)
	var rarity_border := ItemData.rarity_color(rarity)
	if selected:
		style.border_color = Color(0.95, 0.86, 0.48, 1.0)
		style.set_border_width_all(2)
		style.bg_color = Color(0.18, 0.14, 0.1, 0.96)
	elif rarity != ItemData.ItemRarity.COMMON:
		style.border_color = Color(rarity_border.r, rarity_border.g, rarity_border.b, 0.85)
		style.set_border_width_all(2)
	else:
		style.border_color = Color(0.55, 0.45, 0.3, 0.55)
		style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	return style


static func button_style() -> StyleBox:
	var style := _stylebox_texture("buttonLong_brown.png", _PATCH_BUTTON, 14.0, 8.0)
	if style.texture == null:
		return _flat_fallback(Color(0.22, 0.18, 0.14, 1.0), Color(0.5, 0.4, 0.28, 1.0), 4)
	return style


static func button_hover_style() -> StyleBox:
	var style := _stylebox_texture("buttonLong_beige.png", _PATCH_BUTTON, 14.0, 8.0)
	if style.texture == null:
		return button_style()
	return style


static func button_pressed_style() -> StyleBox:
	var style := _stylebox_texture("buttonLong_brown_pressed.png", _PATCH_BUTTON, 14.0, 6.0)
	if style.texture == null:
		return button_style()
	return style


static func button_disabled_style() -> StyleBox:
	var style := _stylebox_texture("buttonLong_grey.png", _PATCH_BUTTON, 14.0, 8.0)
	if style.texture == null:
		return button_style()
	return style


static func square_button_style() -> StyleBox:
	var style := _stylebox_texture("buttonSquare_brown.png", _PATCH_SQUARE, 8.0, 8.0)
	if style.texture == null:
		return button_style()
	return style


static func square_button_pressed_style() -> StyleBox:
	var style := _stylebox_texture("buttonSquare_brown_pressed.png", _PATCH_SQUARE, 8.0, 6.0)
	if style.texture == null:
		return square_button_style()
	return style


static func nav_button_style() -> StyleBox:
	var style := _stylebox_texture("buttonLong_brown.png", _PATCH_BUTTON, 22.0, 12.0)
	if style.texture == null:
		return button_style()
	return style


static func nav_button_hover_style() -> StyleBox:
	var style := _stylebox_texture("buttonLong_beige.png", _PATCH_BUTTON, 22.0, 12.0)
	if style.texture == null:
		return nav_button_style()
	return style


static func nav_button_pressed_style() -> StyleBox:
	var style := _stylebox_texture("buttonLong_brown_pressed.png", _PATCH_BUTTON, 22.0, 10.0)
	if style.texture == null:
		return nav_button_style()
	return style


static func bar_bg() -> StyleBox:
	var style := _stylebox_texture("barBack_horizontalMid.png", 4.0, 2.0, 2.0)
	if style.texture == null:
		return _flat_fallback(Color(0.05, 0.05, 0.05, 0.72), Color(1.0, 1.0, 1.0, 0.06), 2)
	return style


static func bar_fill(color: Color) -> StyleBox:
	var file_name := _bar_fill_texture_for_color(color)
	var style := _stylebox_texture(file_name, 4.0, 1.0, 1.0)
	if style.texture == null:
		var flat := StyleBoxFlat.new()
		flat.bg_color = color
		flat.set_corner_radius_all(2)
		return flat
	return style


static func _bar_fill_texture_for_color(color: Color) -> String:
	## Pick nearest Kenney bar tint from the requested fill color.
	if color.g > color.r and color.g > color.b:
		return "barGreen_horizontalMid.png"
	if color.b > color.r and color.b >= color.g:
		return "barBlue_horizontalBlue.png"
	if color.r > 0.7 and color.g > 0.55:
		return "barYellow_horizontalMid.png"
	return "barRed_horizontalMid.png"


static func compare_up_color() -> Color:
	return Color(0.45, 0.85, 0.5, 1.0)


static func compare_down_color() -> Color:
	return Color(0.9, 0.35, 0.32, 1.0)


static func compare_neutral_color() -> Color:
	return Color(0.65, 0.6, 0.52, 1.0)


static func apply_panel(panel: PanelContainer) -> void:
	if panel == null:
		return
	panel.add_theme_stylebox_override("panel", panel_style())


static func apply_inset_panel(panel: PanelContainer) -> void:
	if panel == null:
		return
	panel.add_theme_stylebox_override("panel", inventory_panel_style())


static func apply_button(button: BaseButton) -> void:
	if button == null:
		return
	button.add_theme_stylebox_override("normal", button_style())
	button.add_theme_stylebox_override("hover", button_hover_style())
	button.add_theme_stylebox_override("pressed", button_pressed_style())
	button.add_theme_stylebox_override("disabled", button_disabled_style())
	button.add_theme_stylebox_override("focus", button_hover_style())
	button.add_theme_color_override("font_color", body_color())
	button.add_theme_color_override("font_hover_color", title_color())
	button.add_theme_color_override("font_pressed_color", gold_color())
	button.add_theme_color_override("font_focus_color", title_color())
	button.add_theme_color_override("font_disabled_color", muted_color())


static func apply_nav_button(button: BaseButton) -> void:
	if button == null:
		return
	button.add_theme_stylebox_override("normal", nav_button_style())
	button.add_theme_stylebox_override("hover", nav_button_hover_style())
	button.add_theme_stylebox_override("pressed", nav_button_pressed_style())
	button.add_theme_stylebox_override("disabled", button_disabled_style())
	button.add_theme_stylebox_override("focus", nav_button_hover_style())
	button.add_theme_color_override("font_color", Color(0.92, 0.86, 0.72, 1.0))
	button.add_theme_color_override("font_hover_color", Color(0.98, 0.92, 0.72, 1.0))
	button.add_theme_color_override("font_pressed_color", Color(0.95, 0.86, 0.55, 1.0))
	button.add_theme_color_override("font_focus_color", Color(0.98, 0.92, 0.72, 1.0))
	button.add_theme_color_override("font_disabled_color", Color(0.45, 0.42, 0.38, 0.75))


static func apply_square_button(button: BaseButton) -> void:
	if button == null:
		return
	button.add_theme_stylebox_override("normal", square_button_style())
	button.add_theme_stylebox_override("hover", _stylebox_texture("buttonSquare_beige.png", _PATCH_SQUARE, 8.0, 8.0))
	button.add_theme_stylebox_override("pressed", square_button_pressed_style())
	button.add_theme_stylebox_override("disabled", _stylebox_texture("buttonSquare_grey.png", _PATCH_SQUARE, 8.0, 8.0))
	button.add_theme_stylebox_override("focus", _stylebox_texture("buttonSquare_beige.png", _PATCH_SQUARE, 8.0, 8.0))


static func apply_project_cursors() -> void:
	var hand := _texture("cursorHand_beige.png")
	var sword := _texture("cursorSword_gold.png")
	if hand != null:
		Input.set_custom_mouse_cursor(hand, Input.CURSOR_ARROW, Vector2(6, 2))
		Input.set_custom_mouse_cursor(hand, Input.CURSOR_POINTING_HAND, Vector2(6, 2))
	if sword != null:
		Input.set_custom_mouse_cursor(sword, Input.CURSOR_CROSS, Vector2(8, 8))


static func title_color() -> Color:
	return Color(0.92, 0.86, 0.72, 1.0)


static func body_color() -> Color:
	return Color(0.85, 0.8, 0.72, 1.0)


static func muted_color() -> Color:
	return Color(0.65, 0.6, 0.52, 1.0)


static func gold_color() -> Color:
	return Color(0.95, 0.82, 0.35, 1.0)


static func hp_color(ratio: float) -> Color:
	if ratio <= 0.25:
		return Color(0.85, 0.18, 0.16, 1.0)
	if ratio <= 0.5:
		return Color(0.88, 0.55, 0.18, 1.0)
	return Color(0.72, 0.18, 0.2, 1.0)


static func xp_color() -> Color:
	return Color(0.42, 0.58, 0.92, 1.0)
