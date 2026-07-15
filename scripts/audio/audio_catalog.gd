class_name AudioCatalog
extends RefCounted
## Authoritative sound id → file path map.
## Replace any WAV under res://audio/ keeping the same filename to swap assets.

enum Kind {
	SFX,
	MUSIC,
	AMBIENT,
}

## id -> { path, kind, loop }
const ENTRIES := {
	# Player
	&"footstep": {"path": "res://audio/sfx/footstep.wav", "kind": Kind.SFX, "loop": false},
	&"player_jump": {"path": "res://audio/sfx/player_jump.wav", "kind": Kind.SFX, "loop": false},
	&"player_attack": {"path": "res://audio/sfx/sword_swing.wav", "kind": Kind.SFX, "loop": false},
	&"sword_swing": {"path": "res://audio/sfx/sword_swing.wav", "kind": Kind.SFX, "loop": false},
	&"player_hit": {"path": "res://audio/sfx/player_hit.wav", "kind": Kind.SFX, "loop": false},
	&"player_death": {"path": "res://audio/sfx/player_death.wav", "kind": Kind.SFX, "loop": false},
	# Enemies
	&"enemy_aggro": {"path": "res://audio/sfx/enemy_aggro.wav", "kind": Kind.SFX, "loop": false},
	&"enemy_attack": {"path": "res://audio/sfx/enemy_attack.wav", "kind": Kind.SFX, "loop": false},
	&"enemy_hit": {"path": "res://audio/sfx/enemy_hit.wav", "kind": Kind.SFX, "loop": false},
	&"hit": {"path": "res://audio/sfx/hit.wav", "kind": Kind.SFX, "loop": false},
	&"enemy_death": {"path": "res://audio/sfx/enemy_death.wav", "kind": Kind.SFX, "loop": false},
	# Environment / interact
	&"chest_open": {"path": "res://audio/sfx/chest_open.wav", "kind": Kind.SFX, "loop": false},
	&"merchant_coin": {"path": "res://audio/sfx/merchant_coin.wav", "kind": Kind.SFX, "loop": false},
	&"merchant_open": {"path": "res://audio/sfx/merchant_open.wav", "kind": Kind.SFX, "loop": false},
	# UI
	&"ui_click": {"path": "res://audio/sfx/ui_click.wav", "kind": Kind.SFX, "loop": false},
	&"ui_inventory_open": {"path": "res://audio/sfx/ui_inventory_open.wav", "kind": Kind.SFX, "loop": false},
	&"ui_inventory_close": {"path": "res://audio/sfx/ui_inventory_close.wav", "kind": Kind.SFX, "loop": false},
	&"ui_quest_complete": {"path": "res://audio/sfx/ui_quest_complete.wav", "kind": Kind.SFX, "loop": false},
	&"ui_level_up": {"path": "res://audio/sfx/ui_level_up.wav", "kind": Kind.SFX, "loop": false},
	# Boss
	&"boss_intro": {"path": "res://audio/sfx/boss_intro.wav", "kind": Kind.SFX, "loop": false},
	&"boss_theme": {"path": "res://audio/music/boss_theme.wav", "kind": Kind.MUSIC, "loop": true},
	&"boss_defeat": {"path": "res://audio/sfx/boss_defeat.wav", "kind": Kind.SFX, "loop": false},
	# Ambient beds
	&"ambient_forest": {"path": "res://audio/ambient/forest.wav", "kind": Kind.AMBIENT, "loop": true},
	&"forest_ambient": {"path": "res://audio/ambient/forest.wav", "kind": Kind.AMBIENT, "loop": true},
	&"ambient_wind": {"path": "res://audio/ambient/wind.wav", "kind": Kind.AMBIENT, "loop": true},
	&"ambient_river": {"path": "res://audio/ambient/river.wav", "kind": Kind.AMBIENT, "loop": true},
	&"ambient_dungeon": {"path": "res://audio/ambient/dungeon.wav", "kind": Kind.AMBIENT, "loop": true},
	&"ambient_cave": {"path": "res://audio/ambient/cave.wav", "kind": Kind.AMBIENT, "loop": true},
	&"ambient_village": {"path": "res://audio/ambient/village.wav", "kind": Kind.AMBIENT, "loop": true},
}

## Region -> { primary, secondary } ambient ids. Secondary may be &"".
const REGION_AMBIENCE := {
	&"village": {"primary": &"ambient_village", "secondary": &"ambient_wind"},
	&"forest": {"primary": &"ambient_forest", "secondary": &"ambient_wind"},
	&"swamp": {"primary": &"ambient_forest", "secondary": &"ambient_river"},
	&"cave": {"primary": &"ambient_cave", "secondary": &""},
	&"ruins": {"primary": &"ambient_dungeon", "secondary": &"ambient_wind"},
	&"corrupted": {"primary": &"ambient_dungeon", "secondary": &"ambient_wind"},
	&"demon_castle": {"primary": &"ambient_dungeon", "secondary": &""},
}


static func entry_for(sound_id: StringName) -> Dictionary:
	return ENTRIES.get(sound_id, {})


static func path_for(sound_id: StringName) -> String:
	var entry := entry_for(sound_id)
	return String(entry.get("path", ""))


static func should_loop(sound_id: StringName) -> bool:
	var entry := entry_for(sound_id)
	return bool(entry.get("loop", false))


static func all_ids() -> Array:
	return ENTRIES.keys()
