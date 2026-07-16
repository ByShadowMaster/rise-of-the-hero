extends Control
## Simple credits overlay.

signal closed

const OverlayScene := preload("res://ui/common/menu_overlay_panel.tscn")

var _overlay: Control
var _credits_label: RichTextLabel


func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay = OverlayScene.instantiate()
	_overlay.name = "Overlay"
	add_child(_overlay)
	_overlay.set("title_text", "Credits")
	if _overlay.has_signal("closed"):
		_overlay.closed.connect(_on_overlay_closed)
	_build_body()


func open() -> void:
	visible = true
	if _overlay.has_method("open"):
		_overlay.call("open")


func close() -> void:
	if _overlay.has_method("close"):
		_overlay.call("close")


func _on_overlay_closed() -> void:
	visible = false
	closed.emit()


func _build_body() -> void:
	var body: MarginContainer = _overlay.call("get_body") as MarginContainer
	if body == null:
		return
	for child in body.get_children():
		child.queue_free()
	_credits_label = RichTextLabel.new()
	_credits_label.name = "CreditsLabel"
	_credits_label.bbcode_enabled = true
	_credits_label.fit_content = false
	_credits_label.scroll_active = true
	_credits_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_credits_label.custom_minimum_size = Vector2(0, 260)
	_credits_label.add_theme_color_override("default_color", UiStyle.body_color())
	_credits_label.text = _credits_bbcode()
	body.add_child(_credits_label)


func _credits_bbcode() -> String:
	return "\n".join([
		"[center][color=#F0E0B0][b]RISE OF THE HERO[/b][/color][/center]",
		"",
		"[center]A fantasy first-person adventure.[/center]",
		"",
		"[color=#C9B27A]Design & Development[/color]",
		"Solo production",
		"",
		"[color=#C9B27A]Art[/color]",
		"Kenney asset packs",
		"Custom scene composition",
		"",
		"[color=#C9B27A]Audio[/color]",
		"Placeholder beds & SFX (swap in production assets)",
		"",
		"[color=#C9B27A]Engine[/color]",
		"Godot Engine",
		"",
		"[center]Thank you for playing.[/center]",
	])
