class_name DemonKing
extends StoryBoss
## Final boss with emphatic multi-phase announcements.


func _ready() -> void:
	super._ready()
	if not phase_changed.is_connected(_on_story_phase_changed):
		phase_changed.connect(_on_story_phase_changed)


func set_phase(phase: int) -> void:
	var previous := current_phase
	super.set_phase(phase)
	if current_phase == previous:
		return
	match current_phase:
		2:
			EventBus.notice.emit("◆ The Demon King's first form cracks — fury floods the hall!")
			_cooldown_scale = 0.7
		3:
			EventBus.notice.emit("◆ Ascension — the Abyss answers its king!")
			_cooldown_scale = 0.5
		4:
			EventBus.notice.emit("◆ Final wrath — the seal-break becomes a scream!")
			_cooldown_scale = 0.42


func _on_story_phase_changed(_phase: int) -> void:
	_apply_story_look()
