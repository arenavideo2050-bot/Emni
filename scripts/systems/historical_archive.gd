extends Node
## HistoricalArchive — read access to collected documents and the
## researched event records behind the Archive UI (Phase 2).
## Documents: data/documents/*.json. Events: data/historical_events/*.json.

const DOCUMENTS_DIR := "res://data/documents/"
const EVENTS_DIR := "res://data/historical_events/"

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
