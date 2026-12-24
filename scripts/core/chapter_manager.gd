extends Node
## ChapterManager — data-driven chapter loading.
##
## Every chapter is a JSON file in data/chapters/. New chapters are added
## as data (+ a scene) without touching core systems. See
## documentation/ARCHITECTURE.md, section B.

const CHAPTERS_DIR := "res://data/chapters/"

var current_chapter: Dictionary = {}
var current_chapter_id: String = ""


func load_chapter_data(chapter_id: String) -> Dictionary:
	var path := CHAPTERS_DIR + chapter_id + ".json"
	if not FileAccess.file_exists(path):
		push_warning("ChapterManager: chapter data not found: %s" % path)
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("ChapterManager: invalid chapter data: %s" % path)
		return {}
	return parsed


## Start a chapter: load its data, remember it, persist as current.
## Returns false when the chapter data is missing/invalid.
func start_chapter(chapter_id: String) -> bool:
	var data := load_chapter_data(chapter_id)
	if data.is_empty():
		return false
	current_chapter = data
	current_chapter_id = chapter_id
	SaveSystem.set_current_chapter(chapter_id)
	return true


func get_missions() -> Array:
	return current_chapter.get("missions", [])


func get_spawn_position() -> Vector3:
	var raw: Array = current_chapter.get("spawn", [0.0, 0.5, 8.0])
	if raw.size() == 3:
		return Vector3(float(raw[0]), float(raw[1]), float(raw[2]))
	return Vector3(0.0, 0.5, 8.0)


func get_display_title() -> String:
	if current_chapter.is_empty():
		return "Bangladesh: The Untold Journey"
	var key := "title_bn" if TranslationServer.get_locale().begins_with("bn") else "title"
	return "%s — %s" % [str(int(current_chapter.get("year", 0))), str(current_chapter.get(key, "Chapter"))]
