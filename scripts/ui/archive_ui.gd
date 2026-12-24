extends CanvasLayer
## Archive UI (Phase 2): collected documents + researched event
## records. Opened with H (the "archive" action). Locks player input
## while open; does not pause the tree.

@onready var panel: PanelContainer = $Control/Panel
@onready var list_box: VBoxContainer = $Control/Panel/Margin/VBox/ListBox
@onready var detail_label: RichTextLabel = $Control/Panel/Margin/VBox/DetailLabel
@onready var close_button: Button = $Control/Panel/Margin/VBox/CloseButton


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
	var documents: Array = HistoricalArchive.get_collected_documents()
	if documents.is_empty():
		var empty := Label.new()
		empty.text = tr("archive_empty")
		list_box.add_child(empty)
	for doc in documents:
		var button := Button.new()
		button.text = tr(str(doc.get("title_key", doc.get("document_id", ""))))
		button.pressed.connect(_show_document.bind(doc))
		list_box.add_child(button)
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
