extends Node
## HistoricalArchive — read access to collected documents and the
## researched event records behind the Archive UI (Phase 2).
## Documents: data/documents/*.json. Events: data/historical_events/*.json.

const DOCUMENTS_DIR := "res://data/documents/"
const EVENTS_DIR := "res://data/historical_events/"

## Phase 19: the gallery lists every record the game ships, chapter by
## chapter, so a half-finished archive still shows how much is missing.
## The list is written out here (not read from the folder) because an
## exported build does not promise a directory listing — a test keeps it
## in step with data/documents/.
const DOCUMENT_IDS := [
	"document_21_february_1952",
	"document_notice_1952",
	"document_student_letter_1952",
	"document_teacher_diary_1952",
	"document_1969_eleven_points",
	"document_1969_leaflet",
	"document_1969_march",
	"document_1970_leaflet",
	"document_1970_notice",
	"document_1970_result",
	"document_1971_ayesha",
	"document_1971_blackout",
	"document_1971_crossing",
	"document_1971_far_bank",
	"document_1971_ferry",
	"document_1971_radio",
	"document_1971_ration",
	"document_1971_river",
	"document_1971_searchlight",
	"document_1971_signal",
	"document_1971_victory",
	"document_1971_wireless",
	"document_2024_archive",
	"document_2024_fare",
	"document_2024_memorial",
	"document_2024_heist",
]

const CHAPTER_ORDER := ["chapter_1952", "chapter_1969", "chapter_1970",
	"chapter_1971", "chapter_2024"]
const CHAPTER_YEARS := {
	"chapter_1952": "1952",
	"chapter_1969": "1969",
	"chapter_1970": "1970",
	"chapter_1971": "1971",
	"chapter_2024": "2024",
}

var _document_cache: Dictionary = {}
var _event_cache: Dictionary = {}


func get_document(document_id: String) -> Dictionary:
	if _document_cache.has(document_id):
		return _document_cache[document_id]
	var path := DOCUMENTS_DIR + document_id + ".json"
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	_document_cache[document_id] = parsed
	return parsed


func get_collected_documents() -> Array:
	var result: Array = []
	var collected: Array = SaveSystem.data.get("progress", {}).get("collected_documents", [])
	for document_id in collected:
		var doc := get_document(str(document_id))
		if not doc.is_empty():
			result.append(doc)
	return result


## Which chapter a record belongs to, guessed from the year in its id.
## Unknown ids come back with "" and the UI files them under "other".
func chapter_of_document(document_id: String) -> String:
	for chapter_id in CHAPTER_ORDER:
		if document_id.contains(str(CHAPTER_YEARS[chapter_id])):
			return str(chapter_id)
	return ""


## Chapters in the order the game tells them.
func chapter_order() -> Array:
	return CHAPTER_ORDER.duplicate()


## "1971" — the year a chapter is about, for headings.
func chapter_year(chapter_id: String) -> String:
	return str(CHAPTER_YEARS.get(chapter_id, chapter_id))


## The whole archive, in chapter order: every record, collected or not.
## Each entry: {document_id, chapter_id, title_key, collected}.
func get_gallery() -> Array:
	var result: Array = []
	for chapter_id in CHAPTER_ORDER:
		var ids: Array = []
		for document_id in DOCUMENT_IDS:
			if chapter_of_document(str(document_id)) == chapter_id:
				ids.append(str(document_id))
		ids.sort()
		for document_id in ids:
			var doc := get_document(str(document_id))
			result.append({
				"document_id": str(document_id),
				"chapter_id": chapter_id,
				"title_key": str(doc.get("title_key", "")),
				"collected": SaveSystem.has_document(str(document_id)),
			})
	return result


## "12 of 23" — what the archive screen prints at the top.
func get_gallery_progress() -> Dictionary:
	var collected := 0
	for document_id in DOCUMENT_IDS:
		if SaveSystem.has_document(str(document_id)):
			collected += 1
	return {"collected": collected, "total": DOCUMENT_IDS.size()}


func get_event_records(chapter_id: String) -> Array:
	var result: Array = []
	var chapter: Dictionary = ChapterManager.load_chapter_data(chapter_id)
	for event_id in chapter.get("historical_events", []):
		var event := _get_event(str(event_id))
		if not event.is_empty():
			result.append(event)
	return result


func _get_event(event_id: String) -> Dictionary:
	if _event_cache.has(event_id):
		return _event_cache[event_id]
	var path := EVENTS_DIR + event_id + ".json"
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	_event_cache[event_id] = parsed
	return parsed
