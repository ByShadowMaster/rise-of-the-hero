class_name AudioCatalog
extends RefCounted
## Authoritative sound id → Kenney OGG path map.
## Packs live under res://audio/kenney_* — see audio/AUDIO_ASSETS.txt.

enum Kind {
	SFX,
	MUSIC,
	AMBIENT,
}

const RPG := "res://audio/kenney_rpg-audio/Audio/"
const UI := "res://audio/kenney_ui-audio/Audio/"
const IMPACT := "res://audio/kenney_impact-sounds/Audio/"
const VOICE := "res://audio/kenney_voiceover-pack/Male/"
const FIGHTER := "res://audio/kenney_voiceover-pack-fighter/Audio/"

## id -> { path, kind, loop, variants? }
## variants: optional PackedStringArray of alternate paths (random pick).
const ENTRIES := {
	# Player
	&"footstep": {
		"path": IMPACT + "footstep_grass_000.ogg",
		"variants": [
			IMPACT + "footstep_grass_001.ogg",
			IMPACT + "footstep_grass_002.ogg",
			IMPACT + "footstep_grass_003.ogg",
			IMPACT + "footstep_grass_004.ogg",
		],
		"kind": Kind.SFX,
		"loop": false,
	},
	&"player_footstep": {
		"path": IMPACT + "footstep_grass_000.ogg",
		"variants": [
			IMPACT + "footstep_grass_001.ogg",
			IMPACT + "footstep_grass_002.ogg",
			IMPACT + "footstep_grass_003.ogg",
			IMPACT + "footstep_grass_004.ogg",
		],
		"kind": Kind.SFX,
		"loop": false,
	},
	&"player_jump": {"path": RPG + "cloth1.ogg", "kind": Kind.SFX, "loop": false},
	&"player_attack": {"path": RPG + "knifeSlice.ogg", "kind": Kind.SFX, "loop": false},
	&"sword_swing": {"path": RPG + "drawKnife1.ogg", "kind": Kind.SFX, "loop": false},
	&"player_dodge": {"path": RPG + "clothBelt.ogg", "kind": Kind.SFX, "loop": false},
	&"player_hit": {"path": IMPACT + "impactPunch_medium_000.ogg", "kind": Kind.SFX, "loop": false},
	&"player_death": {"path": FIGHTER + "you_lose.ogg", "kind": Kind.SFX, "loop": false},
	# Enemies
	&"enemy_aggro": {"path": FIGHTER + "prepare_yourself.ogg", "kind": Kind.SFX, "loop": false},
	&"enemy_attack": {"path": RPG + "chop.ogg", "kind": Kind.SFX, "loop": false},
	&"enemy_hit": {"path": IMPACT + "impactMetal_medium_000.ogg", "kind": Kind.SFX, "loop": false},
	&"hit": {"path": IMPACT + "impactGeneric_light_000.ogg", "kind": Kind.SFX, "loop": false},
	&"enemy_death": {"path": IMPACT + "impactPunch_heavy_000.ogg", "kind": Kind.SFX, "loop": false},
	# Environment / interact
	&"chest_open": {"path": RPG + "doorOpen_1.ogg", "kind": Kind.SFX, "loop": false},
	&"merchant_coin": {"path": RPG + "handleCoins.ogg", "kind": Kind.SFX, "loop": false},
	&"merchant_open": {"path": RPG + "metalClick.ogg", "kind": Kind.SFX, "loop": false},
	# UI (Kenney UI Audio)
	&"ui_click": {"path": UI + "click1.ogg", "kind": Kind.SFX, "loop": false},
	&"ui_inventory": {"path": RPG + "bookOpen.ogg", "kind": Kind.SFX, "loop": false},
	&"ui_inventory_open": {"path": RPG + "bookOpen.ogg", "kind": Kind.SFX, "loop": false},
	&"ui_inventory_close": {"path": RPG + "bookClose.ogg", "kind": Kind.SFX, "loop": false},
	&"ui_quest_complete": {"path": VOICE + "mission_completed.ogg", "kind": Kind.SFX, "loop": false},
	&"ui_level_up": {"path": VOICE + "level_up.ogg", "kind": Kind.SFX, "loop": false},
	# Boss: fighter VO + combat stingers (packs have no long music beds)
	&"boss_intro": {"path": FIGHTER + "fight.ogg", "kind": Kind.SFX, "loop": false},
	&"boss_intro_music": {"path": FIGHTER + "prepare_yourself.ogg", "kind": Kind.SFX, "loop": false},
	&"boss_theme": {"path": FIGHTER + "battle_mode.ogg", "kind": Kind.MUSIC, "loop": true},
	&"boss_combat_music": {"path": FIGHTER + "battle_mode.ogg", "kind": Kind.MUSIC, "loop": true},
	&"boss_defeat": {"path": FIGHTER + "you_lose.ogg", "kind": Kind.SFX, "loop": false},
	&"boss_victory": {"path": FIGHTER + "you_win.ogg", "kind": Kind.MUSIC, "loop": false},
	&"boss_victory_music": {"path": FIGHTER + "flawless_victory.ogg", "kind": Kind.MUSIC, "loop": false},
	# Weather one-shots (no looping ambient beds in these Kenney packs)
	&"weather_thunder": {"path": IMPACT + "impactBell_heavy_000.ogg", "kind": Kind.SFX, "loop": false},
}

## Region ambience disabled until a dedicated ambient pack is added.
## Keys kept so callers stay valid; AudioManager skips empty paths.
const REGION_AMBIENCE := {
	&"village": {"primary": &"", "secondary": &""},
	&"forest": {"primary": &"", "secondary": &""},
	&"swamp": {"primary": &"", "secondary": &""},
	&"cave": {"primary": &"", "secondary": &""},
	&"ruins": {"primary": &"", "secondary": &""},
	&"corrupted": {"primary": &"", "secondary": &""},
	&"demon_castle": {"primary": &"", "secondary": &""},
}


static func entry_for(sound_id: StringName) -> Dictionary:
	return ENTRIES.get(sound_id, {})


static func path_for(sound_id: StringName) -> String:
	var entry := entry_for(sound_id)
	return String(entry.get("path", ""))


static func variant_paths(sound_id: StringName) -> PackedStringArray:
	var entry := entry_for(sound_id)
	var out := PackedStringArray()
	var primary: String = String(entry.get("path", ""))
	if not primary.is_empty():
		out.append(primary)
	var variants: Variant = entry.get("variants", [])
	if typeof(variants) == TYPE_ARRAY or typeof(variants) == TYPE_PACKED_STRING_ARRAY:
		for path in variants:
			var p: String = String(path)
			if not p.is_empty() and not out.has(p):
				out.append(p)
	return out


static func should_loop(sound_id: StringName) -> bool:
	var entry := entry_for(sound_id)
	return bool(entry.get("loop", false))


static func all_ids() -> Array:
	return ENTRIES.keys()
