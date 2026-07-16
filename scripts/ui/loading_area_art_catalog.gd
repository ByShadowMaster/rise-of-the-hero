class_name LoadingAreaArtCatalog
extends RefCounted
## Maps destination context → loading artwork path and presentation.
## Drop replacement textures at the listed paths (same filename) to swap art.

const DEFAULT_ART := "res://assets/ui/loading/default.png"

## area_id -> { title, art_path, accent }
const AREAS := {
	&"menu": {
		"title": "Main Menu",
		"art_path": "res://assets/ui/loading/menu.png",
		"accent": Color(0.55, 0.62, 0.58, 1.0),
	},
	&"village": {
		"title": "Village",
		"art_path": "res://assets/ui/loading/village.png",
		"accent": Color(0.62, 0.52, 0.32, 1.0),
	},
	&"forest": {
		"title": "Great Forest",
		"art_path": "res://assets/ui/loading/forest.png",
		"accent": Color(0.28, 0.48, 0.32, 1.0),
	},
	&"cave": {
		"title": "Ancient Cave",
		"art_path": "res://assets/ui/loading/cave.png",
		"accent": Color(0.32, 0.3, 0.42, 1.0),
	},
	&"ruins": {
		"title": "Ruined Kingdom",
		"art_path": "res://assets/ui/loading/ruins.png",
		"accent": Color(0.5, 0.46, 0.4, 1.0),
	},
	&"swamp": {
		"title": "Swamp",
		"art_path": "res://assets/ui/loading/swamp.png",
		"accent": Color(0.3, 0.4, 0.28, 1.0),
	},
	&"corrupted": {
		"title": "Corrupted Lands",
		"art_path": "res://assets/ui/loading/corrupted.png",
		"accent": Color(0.48, 0.2, 0.28, 1.0),
	},
	&"demon_castle": {
		"title": "Demon Castle",
		"art_path": "res://assets/ui/loading/demon_castle.png",
		"accent": Color(0.42, 0.18, 0.22, 1.0),
	},
	&"game": {
		"title": "Open World",
		"art_path": "res://assets/ui/loading/default.png",
		"accent": Color(0.7, 0.58, 0.3, 1.0),
	},
}


static func entry_for(area_id: StringName) -> Dictionary:
	if AREAS.has(area_id):
		return AREAS[area_id]
	return AREAS[&"game"]


static func title_for(area_id: StringName) -> String:
	return String(entry_for(area_id).get("title", "Loading"))


static func art_path_for(area_id: StringName) -> String:
	return String(entry_for(area_id).get("art_path", DEFAULT_ART))


static func accent_for(area_id: StringName) -> Color:
	return entry_for(area_id).get("accent", Color(0.7, 0.58, 0.3, 1.0)) as Color


static func resolve_texture(area_id: StringName) -> Texture2D:
	var path := art_path_for(area_id)
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	if path != DEFAULT_ART and ResourceLoader.exists(DEFAULT_ART):
		return load(DEFAULT_ART) as Texture2D
	return null
