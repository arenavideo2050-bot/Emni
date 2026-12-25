extends CanvasLayer
## Archive UI (Phase 2): collected documents + researched event
## records. Opened with H (the "archive" action). Locks player input
## while open; does not pause the tree.

@onready var panel: PanelContainer = $Control/Panel
@onready var list_box: VBoxContainer = $Control/Panel/Margin/VBox/ListBox
@onready var detail_label: RichTextLabel = $Control/Panel/Margin/VBox/DetailLabel
@onready var close_button: Button = $Control/Panel/Margin/VBox/CloseButton

## How many records are still out there — read by the tests.
var _locked_count: int = 0


func _ready() -> void:
	add_to_group("archive_ui")
	visible = false
	panel.visible = false
	close_button.text = tr("archive_close")
	close_button.pressed.connect(close_archive)


func toggle_archive() -> void:
	if visible:
		close_archive()
	else:
		open_archive()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("archive"):
		if visible:
			close_archive()
		else:
			open_archive()
		get_viewport().set_input_as_handled()


func open_archive() -> void:
	visible = true
	panel.visible = true
	_rebuild()
	var half := 310.0 if UIManager.is_portrait() else 380.0
	panel.offset_left = -half
	panel.offset_right = half
	UIManager.set_cursor_needed("archive", true)
	get_tree().call_group("player", "set_input_locked", true)


func close_archive() -> void:
	visible = false
	panel.visible = false
	UIManager.set_cursor_needed("archive", false)
	get_tree().call_group("player", "set_input_locked", false)


func _rebuild() -> void:
	for child in list_box.get_children():
		child.queue_free()
	# Phase 19: the gallery shows every record, not just what you carry.
	# Missing ones are greyed out, so the archive reads as a checklist.
	var gallery: Array = HistoricalArchive.get_gallery()
	var progress: Dictionary = HistoricalArchive.get_gallery_progress()
	var counter := Label.new()
	counter.name = "GalleryCounter"
	counter.text = tr("archive_gallery_count") % [int(progress.get("collected", 0)),
		int(progress.get("total", 0))]
	counter.modulate = Color(0.98, 0.86, 0.6)
	list_box.add_child(counter)
	var total := 0
	for chapter_id in HistoricalArchive.chapter_order():
		var entries: Array = []
		for entry in gallery:
			if str(entry.get("chapter_id", "")) == chapter_id:
				entries.append(entry)
		if entries.is_empty():
			continue
		var header := Label.new()
		header.text = HistoricalArchive.chapter_year(chapter_id).to_upper()
		header.modulate = Color(0.75, 0.8, 0.85)
		list_box.add_child(header)
		for entry in entries:
			total += 1
			var collected := bool(entry.get("collected", false))
			var button := Button.new()
			button.disabled = not collected
			if collected:
				var doc := HistoricalArchive.get_document(str(entry.get("document_id", "")))
				button.text = tr(str(doc.get("title_key", entry.get("document_id", ""))))
				button.pressed.connect(_show_document.bind(doc))
			else:
				button.text = tr("archive_locked")
				button.tooltip_text = tr("archive_locked_hint")
			button.set_meta("document_id", str(entry.get("document_id", "")))
			button.set_meta("collected", collected)
			list_box.add_child(button)
	_locked_count = total - int(progress.get("collected", 0))
	list_box.add_child(HSeparator.new())
	var events_title := Label.new()
	events_title.text = tr("archive_events")
	list_box.add_child(events_title)
	for event in HistoricalArchive.get_event_records(ChapterManager.current_chapter_id):
		var button := Button.new()
		button.text = _localized(event, "title")
		button.pressed.connect(_show_event.bind(event))
		list_box.add_child(button)
	detail_label.text = ""


## Buttons currently in the document gallery (headers excluded).
func gallery_entries() -> Array:
	var result: Array = []
	for child in list_box.get_children():
		var button := child as Button
		if button != null and button.has_meta("document_id"):
			result.append(button)
	return result


func locked_count() -> int:
	return _locked_count


func _show_document(doc: Dictionary) -> void:
	var text := tr(str(doc.get("title_key", ""))) + "\n\n" + tr(str(doc.get("body_key", "")))
	if str(doc.get("source", "")) != "":
		text += "\n\n" + tr("archive_source") + ": " + str(doc["source"])
	if bool(doc.get("fictional", false)):
		text += "\n\n" + tr("archive_fictional") + ": true"
	detail_label.text = text


func _show_event(event: Dictionary) -> void:
	var text := _localized(event, "title") + "\n\n" + _localized(event, "historical_context")
	var facts: Array = event.get("verified_facts", [])
	if not facts.is_empty():
		text += "\n\n" + tr("archive_verified") + ":\n"
		for fact in facts:
			text += "• " + str(fact) + "\n"
	var fictional: Array = event.get("fictional_elements", [])
	if not fictional.is_empty():
		text += "\n" + tr("archive_fictional") + ":\n"
		for element in fictional:
			text += "• " + str(element) + "\n"
	if str(event.get("confidence_level", "")) != "":
		text += "\n" + tr("archive_confidence") + ": " + str(event["confidence_level"])
	detail_label.text = text


func _localized(record: Dictionary, base_key: String) -> String:
	if TranslationServer.get_locale().begins_with("bn") and str(record.get(base_key + "_bn", "")) != "":
		return str(record[base_key + "_bn"])
	return str(record.get(base_key, ""))
