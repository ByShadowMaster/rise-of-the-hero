class_name DialogueData
extends Resource
## Ordered dialogue lines used by NPCs.

@export var speaker_name: String = ""
@export var lines: Array[DialogueLine] = []


func get_texts() -> PackedStringArray:
	var texts: PackedStringArray = PackedStringArray()
	for line in lines:
		if line != null and not line.text.is_empty():
			texts.append(line.text)
	return texts


func get_line(index: int) -> DialogueLine:
	if index < 0 or index >= lines.size():
		return null
	return lines[index]
