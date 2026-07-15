class_name AreaData
extends Resource
## World area metadata for travel and unlocks.

@export var id: StringName = &""
@export var display_name: String = ""
@export var scene_path: String = ""
@export var is_safe_zone: bool = false
@export var required_key_fragments: int = 0
@export var connected_areas: Array[StringName] = []
