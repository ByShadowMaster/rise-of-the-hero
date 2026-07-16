class_name MenuNavButton
extends Button
## Reusable main-menu style button with hover motion and focus polish.

signal activated

@export var hover_scale: float = 1.035
@export var accent_on_focus: bool = true

var _tween: Tween
var _indicator: ColorRect


func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_apply_styles()
	_ensure_indicator()
	resized.connect(_on_resized)
	mouse_entered.connect(_on_hover_entered)
	mouse_exited.connect(_on_hover_exited)
	focus_entered.connect(_on_focus_entered)
	focus_exited.connect(_on_focus_exited)
	pressed.connect(_on_pressed)
	_on_resized()
	_set_indicator_visible(false)


func _apply_styles() -> void:
	add_theme_font_size_override("font_size", 20)
	UiStyle.apply_nav_button(self)


func _ensure_indicator() -> void:
	_indicator = ColorRect.new()
	_indicator.name = "FocusIndicator"
	_indicator.color = Color(0.86, 0.7, 0.34, 0.95)
	_indicator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_indicator.anchor_left = 0.0
	_indicator.anchor_top = 0.2
	_indicator.anchor_right = 0.0
	_indicator.anchor_bottom = 0.8
	_indicator.offset_left = 4.0
	_indicator.offset_right = 7.0
	add_child(_indicator)
	move_child(_indicator, 0)


func _on_resized() -> void:
	custom_minimum_size = Vector2(maxi(220, int(size.x)), 46)
	pivot_offset = size * 0.5


func _on_hover_entered() -> void:
	if disabled:
		return
	_animate_scale(hover_scale)
	_set_indicator_visible(true)


func _on_hover_exited() -> void:
	if has_focus():
		return
	_animate_scale(1.0)
	_set_indicator_visible(false)


func _on_focus_entered() -> void:
	if disabled:
		return
	_animate_scale(hover_scale)
	_set_indicator_visible(accent_on_focus)


func _on_focus_exited() -> void:
	if is_hovered():
		return
	_animate_scale(1.0)
	_set_indicator_visible(false)


func _on_pressed() -> void:
	activated.emit()


func _animate_scale(target: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "scale", Vector2(target, target), 0.14)


func _set_indicator_visible(visible_now: bool) -> void:
	if _indicator == null:
		return
	_indicator.visible = visible_now and not disabled


func set_menu_font_size(size_px: int) -> void:
	add_theme_font_size_override("font_size", size_px)
