extends Node
## CharacterSystem — playable characters (Phase 2).
## Loads data/characters/*.json, applies a character to the player
## and persists the selection. Tab / C cycles characters.

signal character_changed(character_name: String)

const CHARACTERS_DIR := "res://data/characters/"

var characters: Dictionary = {}
var character_order: Array = []
var current_character_id: String = "student_01"


func _ready() -> void:
	load_characters()


func load_characters() -> void:
	characters.clear()
	character_order.clear()
	var dir := DirAccess.open(CHARACTERS_DIR)
	if dir == null:
		push_warning("CharacterSystem: cannot open " + CHARACTERS_DIR)
		return
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if file_name.ends_with(".json"):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CHARACTERS_DIR + file_name))
			if typeof(parsed) == TYPE_DICTIONARY and str(parsed.get("character_id", "")) != "":
				characters[str(parsed["character_id"])] = parsed
				character_order.append(str(parsed["character_id"]))
		file_name = dir.get_next()
	dir.list_dir_end()
	character_order.sort()


static func validate_character_data(data: Dictionary) -> bool:
	return str(data.get("character_id", "")) != "" \
		and str(data.get("name", "")) != "" \
		and data.has("walk_speed") \
		and data.has("sprint_speed") \
		and data.has("color")


func is_character_for_chapter(character_id: String, chapter_id: String) -> bool:
	if not characters.has(character_id):
		return false
	var chapters: Array = characters[character_id].get("chapters", [])
	return chapters.is_empty() or chapters.has(chapter_id)


func get_display_name(character: Dictionary) -> String:
	if TranslationServer.get_locale().begins_with("bn") and str(character.get("name_bn", "")) != "":
		return str(character["name_bn"])
	return str(character.get("name", "Character"))


func apply_character(character_id: String) -> void:
	if not characters.has(character_id):
		return
	current_character_id = character_id
	SaveSystem.set_current_character(character_id)
	var data: Dictionary = characters[character_id]
	get_tree().call_group("player", "apply_character", data)
	character_changed.emit(get_display_name(data))


func cycle_character() -> void:
	if character_order.is_empty():
		return
	var next_index := (character_order.find(current_character_id) + 1) % character_order.size()
	apply_character(str(character_order[next_index]))
