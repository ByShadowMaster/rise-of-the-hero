extends CanvasLayer
## Persistent combat HUD: HP, XP, gold, hotbar, prompts.

@onready var health_bar: StatBarView = %HealthBar
@onready var experience_bar: StatBarView = %ExperienceBar
@onready var gold_counter: GoldCounterView = %GoldCounter
@onready var interact_label: Label = %InteractLabel
@onready var hit_marker: Label = %HitMarker
@onready var pickup_label: Label = %PickupLabel
@onready var level_label: Label = %LevelLabel
@onready var quest_tracker: Label = %QuestTracker


func _ready() -> void:
	interact_label.visible = false
	hit_marker.visible = false
	pickup_label.visible = false
	health_bar.set_title("HEALTH")
	experience_bar.set_title("EXPERIENCE")
	experience_bar.set_fill_color(UiStyle.xp_color())
	interact_label.add_theme_color_override("font_color", UiStyle.title_color())
	pickup_label.add_theme_color_override("font_color", Color(0.85, 0.95, 0.7, 1))
	level_label.add_theme_color_override("font_color", UiStyle.muted_color())
	quest_tracker.add_theme_color_override("font_color", UiStyle.body_color())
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


func _on_health_changed(current: int, maximum: int) -> void:
	var ratio: float = 0.0 if maximum <= 0 else float(current) / float(maximum)
	health_bar.set_fill_color(UiStyle.hp_color(ratio))
	health_bar.set_values(current, maximum, "%d / %d" % [current, maximum])


func _on_experience_changed(current: int, required: int, level: int) -> void:
	experience_bar.set_values(current, maxi(1, required), "%d / %d" % [current, required])
	level_label.text = "Lv %d" % level


func _on_gold_changed(amount: int) -> void:
	gold_counter.set_gold(amount)


func _on_interaction_available(prompt: String) -> void:
	interact_label.text = "[E] %s" % prompt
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
	tween.tween_property(hit_marker, "modulate:a", 0.0, 0.45)
	tween.tween_callback(func() -> void: hit_marker.visible = false)


func _on_item_picked_up(item: ItemData, quantity: int) -> void:
	if item == null:
		return
	var rarity := ItemData.get_rarity(item)
	_show_pickup_toast(
		"Picked up [%s] %s x%d" % [ItemData.rarity_label(rarity), item.display_name, quantity],
		ItemData.rarity_color(rarity)
	)


func _on_potion_used(potion: PotionData, heal_amount: int) -> void:
	_show_pickup_toast("Used %s (+%d HP)" % [potion.display_name, heal_amount], UiStyle.body_color())


func _on_notice(message: String) -> void:
	var color := Color(0.85, 0.95, 0.7, 1.0)
	var hold := 1.2
	if message.begins_with("◆"):
		color = Color(0.95, 0.88, 0.55, 1.0)
		hold = 2.6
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
	hold_seconds: float = 1.2
) -> void:
	pickup_label.text = text
	pickup_label.add_theme_color_override("font_color", color)
	pickup_label.visible = true
	pickup_label.modulate = Color(1, 1, 1, 1)
	var tween := create_tween()
	tween.tween_interval(hold_seconds)
	tween.tween_property(pickup_label, "modulate:a", 0.0, 0.4)
	tween.tween_callback(func() -> void: pickup_label.visible = false)


func _on_quest_changed(_quest_id: StringName) -> void:
	_refresh_quest_tracker()


func _refresh_quest_tracker() -> void:
	var text: String = QuestManager.get_active_tracker_text()
	quest_tracker.text = text
	quest_tracker.visible = not text.is_empty()
