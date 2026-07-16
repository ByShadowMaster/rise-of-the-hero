extends CanvasLayer
## Modern minimal RPG HUD: vitals, XP, gold, hotbar, quest tracker.
## Scales with resolution and keeps clusters readable on ultrawide.

const SAFE_CONTENT_WIDTH: float = 1920.0
const EDGE_PAD: float = 24.0
const VITALS_WIDTH: float = 268.0
const QUEST_WIDTH: float = 272.0
const HOTBAR_HALF_WIDTH: float = 236.0

@onready var root: Control = %Root
@onready var vitals_anchor: Control = %VitalsAnchor
@onready var vitals_panel: PanelContainer = %VitalsPanel
@onready var top_right_anchor: Control = %TopRightAnchor
@onready var hotbar_anchor: Control = %HotbarAnchor
@onready var center_stack: VBoxContainer = %CenterStack
@onready var health_bar: StatBarView = %HealthBar
@onready var experience_bar: StatBarView = %ExperienceBar
@onready var gold_counter: GoldCounterView = %GoldCounter
@onready var hotbar: HotbarView = %Hotbar
@onready var interact_label: Label = %InteractLabel
@onready var hit_marker: Label = %HitMarker
@onready var pickup_label: Label = %PickupLabel
@onready var level_label: Label = %LevelLabel
@onready var health_value: Label = %HealthValue
@onready var quest_tracker_panel: PanelContainer = %QuestTrackerPanel
@onready var quest_eyebrow: Label = %QuestEyebrow
@onready var quest_title: Label = %QuestTitle
@onready var quest_objective: Label = %QuestObjective

var _hud_scale: float = 1.0


func _ready() -> void:
	interact_label.visible = false
	hit_marker.visible = false
	pickup_label.visible = false
	quest_tracker_panel.visible = false

	vitals_panel.add_theme_stylebox_override("panel", UiStyle.hud_panel_style())
	quest_tracker_panel.add_theme_stylebox_override("panel", UiStyle.hud_panel_style())

	health_bar.set_compact(true)
	experience_bar.set_compact(true)
	experience_bar.set_fill_color(UiStyle.xp_color())
	health_bar.set_bar_height(12.0)
	experience_bar.set_bar_height(5.0)

	level_label.add_theme_color_override("font_color", UiStyle.title_color())
	health_value.add_theme_color_override("font_color", UiStyle.muted_color())
	quest_eyebrow.add_theme_color_override("font_color", UiStyle.gold_color())
	quest_title.add_theme_color_override("font_color", UiStyle.title_color())
	quest_objective.add_theme_color_override("font_color", UiStyle.body_color())
	interact_label.add_theme_color_override("font_color", UiStyle.title_color())
	pickup_label.add_theme_color_override("font_color", Color(0.85, 0.95, 0.7, 1))

	root.resized.connect(_apply_responsive_layout)
	call_deferred("_apply_responsive_layout")

	EventBus.player_health_changed.connect(_on_health_changed)
	EventBus.player_experience_changed.connect(_on_experience_changed)
	EventBus.player_gold_changed.connect(_on_gold_changed)
	EventBus.interaction_available.connect(_on_interaction_available)
	EventBus.interaction_cleared.connect(_on_interaction_cleared)
	EventBus.damage_dealt.connect(_on_damage_dealt)
	EventBus.item_picked_up.connect(_on_item_picked_up)
	EventBus.notice.connect(_on_notice)
	EventBus.quest_accepted.connect(_on_quest_changed)
	EventBus.quest_updated.connect(_on_quest_changed)
	EventBus.quest_completed.connect(_on_quest_changed)
	InventoryManager.potion_used.connect(_on_potion_used)
	_on_gold_changed(InventoryManager.gold)
	_on_health_changed(100, 100)
	_refresh_quest_tracker()


func _apply_responsive_layout() -> void:
	if root == null:
		return
	var size: Vector2 = root.size
	if size.x < 32.0 or size.y < 32.0:
		return

	_hud_scale = clampf(size.y / 1080.0, 0.82, 1.2)
	var side_inset: float = _ultrawide_side_inset(size.x)
	var bottom_pad: float = EDGE_PAD * _hud_scale
	var top_pad: float = 20.0 * _hud_scale

	var vitals_w: float = VITALS_WIDTH * _hud_scale
	var vitals_h: float = 92.0 * _hud_scale
	vitals_anchor.offset_left = side_inset
	vitals_anchor.offset_right = side_inset + vitals_w
	vitals_anchor.offset_top = -vitals_h - bottom_pad
	vitals_anchor.offset_bottom = -bottom_pad

	var quest_w: float = QUEST_WIDTH * _hud_scale
	top_right_anchor.offset_left = -quest_w - side_inset
	top_right_anchor.offset_right = -side_inset
	top_right_anchor.offset_top = top_pad
	top_right_anchor.offset_bottom = top_pad + 210.0 * _hud_scale

	var hotbar_half: float = HOTBAR_HALF_WIDTH * _hud_scale
	var hotbar_h: float = 70.0 * _hud_scale
	hotbar_anchor.offset_left = -hotbar_half
	hotbar_anchor.offset_right = hotbar_half
	hotbar_anchor.offset_top = -hotbar_h - bottom_pad
	hotbar_anchor.offset_bottom = -bottom_pad

	var center_w: float = 220.0 * _hud_scale
	center_stack.offset_left = -center_w
	center_stack.offset_right = center_w
	center_stack.offset_top = 24.0 * _hud_scale
	center_stack.offset_bottom = 120.0 * _hud_scale

	if hotbar and hotbar.has_method("set_hud_scale"):
		hotbar.set_hud_scale(_hud_scale)

	level_label.add_theme_font_size_override("font_size", int(round(12 * _hud_scale)))
	health_value.add_theme_font_size_override("font_size", int(round(11 * _hud_scale)))
	quest_eyebrow.add_theme_font_size_override("font_size", int(round(10 * _hud_scale)))
	quest_title.add_theme_font_size_override("font_size", int(round(13 * _hud_scale)))
	quest_objective.add_theme_font_size_override("font_size", int(round(12 * _hud_scale)))
	interact_label.add_theme_font_size_override("font_size", int(round(15 * _hud_scale)))
	pickup_label.add_theme_font_size_override("font_size", int(round(14 * _hud_scale)))
	health_bar.set_bar_height(12.0 * _hud_scale)
	experience_bar.set_bar_height(5.0 * _hud_scale)


func _ultrawide_side_inset(viewport_width: float) -> float:
	# Keep HUD clusters inside a readable content band on ultrawide monitors.
	var excess: float = maxf(0.0, viewport_width - SAFE_CONTENT_WIDTH)
	return EDGE_PAD + excess * 0.5


func _on_health_changed(current: int, maximum: int) -> void:
	var ratio: float = 0.0 if maximum <= 0 else float(current) / float(maximum)
	health_bar.set_fill_color(UiStyle.hp_color(ratio))
	health_bar.set_values(current, maximum, "")
	health_value.text = "%d / %d" % [current, maximum]


func _on_experience_changed(current: int, required: int, level: int) -> void:
	experience_bar.set_values(current, maxi(1, required), "")
	level_label.text = "LV %d" % level


func _on_gold_changed(amount: int) -> void:
	gold_counter.set_gold(amount)


func _on_interaction_available(prompt: String) -> void:
	var key := SettingsManager.binding_label("interact") if SettingsManager else "E"
	interact_label.text = "[%s]  %s" % [key, prompt]
	interact_label.visible = true


func _on_interaction_cleared() -> void:
	interact_label.visible = false


func _on_damage_dealt(target: Node, info: DamageInfo) -> void:
	if info == null or info.amount <= 0:
		return
	if target == null or not target.is_in_group("enemy"):
		return
	hit_marker.text = "-%d" % info.amount
	hit_marker.visible = true
	hit_marker.modulate.a = 1.0
	var tween := create_tween()
	tween.tween_property(hit_marker, "modulate:a", 0.0, 0.4)
	tween.tween_callback(func() -> void: hit_marker.visible = false)


func _on_item_picked_up(item: ItemData, quantity: int) -> void:
	if item == null:
		return
	var rarity := ItemData.get_rarity(item)
	_show_pickup_toast(
		"+ %s x%d" % [item.display_name, quantity],
		ItemData.rarity_color(rarity)
	)


func _on_potion_used(potion: PotionData, heal_amount: int) -> void:
	_show_pickup_toast("+%d HP · %s" % [heal_amount, potion.display_name], UiStyle.body_color())


func _on_notice(message: String) -> void:
	var color := Color(0.85, 0.95, 0.7, 1.0)
	var hold := 1.15
	if message.begins_with("◆"):
		color = Color(0.95, 0.88, 0.55, 1.0)
		hold = 2.4
	elif message.contains("[Legendary]"):
		color = ItemData.rarity_color(ItemData.ItemRarity.LEGENDARY)
	elif message.contains("[Epic]"):
		color = ItemData.rarity_color(ItemData.ItemRarity.EPIC)
	elif message.contains("[Rare]"):
		color = ItemData.rarity_color(ItemData.ItemRarity.RARE)
	_show_pickup_toast(message, color, hold)


func _show_pickup_toast(
	text: String,
	color: Color = Color(0.85, 0.95, 0.7, 1.0),
	hold_seconds: float = 1.15
) -> void:
	pickup_label.text = text
	pickup_label.add_theme_color_override("font_color", color)
	pickup_label.visible = true
	pickup_label.modulate = Color(1, 1, 1, 1)
	var tween := create_tween()
	tween.tween_interval(hold_seconds)
	tween.tween_property(pickup_label, "modulate:a", 0.0, 0.35)
	tween.tween_callback(func() -> void: pickup_label.visible = false)


func _on_quest_changed(_quest_id: StringName) -> void:
	_refresh_quest_tracker()


func _refresh_quest_tracker() -> void:
	var info: Dictionary = QuestManager.get_active_tracker_info()
	if info.is_empty():
		quest_tracker_panel.visible = false
		return
	quest_tracker_panel.visible = true
	var region: String = String(info.get("region", ""))
	quest_eyebrow.text = "QUEST" if region.is_empty() else region.to_upper()
	quest_title.text = String(info.get("title", ""))
	var objective: String = String(info.get("objective", ""))
	if objective.is_empty():
		quest_objective.visible = false
		quest_objective.text = ""
	else:
		quest_objective.visible = true
		quest_objective.text = "%s  %d/%d" % [
			objective,
			int(info.get("current", 0)),
			int(info.get("required", 0)),
		]
