extends CanvasLayer
## Dialogue UI: speaker line, text, Next button and choice buttons.
## Driven by DialogueSystem signals.

@onready var speaker_label: Label = $Control/Panel/Margin/VBox/SpeakerLabel
@onready var text_label: RichTextLabel = $Control/Panel/Margin/VBox/TextLabel
@onready var next_button: Button = $Control/Panel/Margin/VBox/NextButton
@onready var choices_box: VBoxContainer = $Control/Panel/Margin/VBox/ChoicesBox


func _ready() -> void:
	visible = false
	DialogueSystem.register_ui(self)
	DialogueSystem.line_changed.connect(_on_line_changed)
	DialogueSystem.choices_shown.connect(_on_choices_shown)
	DialogueSystem.dialogue_started.connect(_on_dialogue_started)
	next_button.text = tr("dialogue_ui_next")
	next_button.pressed.connect(DialogueSystem.advance)


func _on_dialogue_started(_dialogue_id: String) -> void:
	for child in choices_box.get_children():
		child.queue_free()
	choices_box.visible = false
	next_button.visible = true


func _on_line_changed(speaker: String, text: String) -> void:
	speaker_label.text = speaker
	text_label.text = text
	choices_box.visible = false
	next_button.visible = true


func _on_choices_shown(choices: Array) -> void:
	for child in choices_box.get_children():
		child.queue_free()
	next_button.visible = false
	choices_box.visible = true
	for index in choices.size():
		var button := Button.new()
		button.text = tr(str(choices[index].get("text_key", "")))
		button.pressed.connect(_on_choice_pressed.bind(index))
		choices_box.add_child(button)
		if index == 0:
			button.grab_focus()  # keyboard: arrows + Enter


func _on_choice_pressed(index: int) -> void:
	DialogueSystem.choose(index)
