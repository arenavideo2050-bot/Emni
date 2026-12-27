extends Node
## CharacterSystem — playable characters (Phase 2).
## Loads data/characters/*.json, applies a character to the player
## and persists the selection. Tab / C cycles characters.

signal character_changed(character_name: String)

const CHARACTERS_DIR := "res://data/characters/"

## Phase 23: every protagonist is a different way to play, not a different
## shirt. The data files own walking speed and colour; the profile owns what
## they carry and what they listen to. Unknown ids get the fallback.
##   weapon  — what is in their hand on a switch ("" = fists)
##   rounds  — how much ammunition that weapon starts with
##   station — the dial index their radio opens on
##   role    — a localisation key for the switch toast
const PROFILES := {
	"student_01": {"weapon": "", "rounds": 0, "station": 0, "role": "profile_student"},
	"student_2024": {"weapon": "pistol", "rounds": 14, "station": 1, "role": "profile_runner"},
	"fighter_01": {"weapon": "rifle", "rounds": 20, "station": 1, "role": "profile_fighter"},
	"refugee_01": {"weapon": "", "rounds": 0, "station": 0, "role": "profile_refugee"},
	"rickshaw_01": {"weapon": "", "rounds": 0, "station": 0, "role": "profile_driver"},
}
const DEFAULT_PROFILE := {"weapon": "", "rounds": 0, "station": 0, "role": "profile_student"}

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
	_apply_profile(character_id)
	character_changed.emit(get_display_name(data))


## The part of a character the data files do not carry.
func profile_for(character_id: String) -> Dictionary:
	if PROFILES.has(character_id):
		return PROFILES[character_id]
	return DEFAULT_PROFILE


## Hand them their weapon and their station.
func _apply_profile(character_id: String) -> void:
	if not is_inside_tree():
		return
	var profile := profile_for(character_id)
	var combat := get_tree().get_first_node_in_group("player_combat")
	if combat != null and combat.has_method("equip"):
		var weapon := str(profile.get("weapon", ""))
		if weapon == "" or weapon == "fists":
			if combat.has_method("switch_to_fists"):
				combat.call("switch_to_fists")
		else:
			combat.call("equip", weapon, int(profile.get("rounds", 8)))
	var radio := get_tree().get_first_node_in_group("radio")
	if radio != null and radio.has_method("select_station"):
		radio.call("select_station", int(profile.get("station", 0)))
	get_tree().call_group("hud", "set_character_role", tr(str(profile.get("role", "profile_student"))))


func cycle_character() -> void:
	if character_order.is_empty():
		return
	var next_index := (character_order.find(current_character_id) + 1) % character_order.size()
	apply_character(str(character_order[next_index]))
