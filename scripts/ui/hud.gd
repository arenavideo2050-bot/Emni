class_name HUD
extends CanvasLayer
## HUD — chapter title, FPS readout, interact prompt and the
## info panel used by interactables (notice boards, documents).

@onready var chapter_label: Label = $Control/ChapterLabel
@onready var fps_label: Label = $Control/FPSLabel
@onready var prompt_label: Label = $Control/InteractPrompt
@onready var info_panel: PanelContainer = $Control/InfoPanel
@onready var info_title: Label = $Control/InfoPanel/Margin/VBox/InfoTitle
@onready var info_body: RichTextLabel = $Control/InfoPanel/Margin/VBox/InfoBody
@onready var close_button: Button = $Control/InfoPanel/Margin/VBox/CloseButton
@onready var mission_title_label: Label = $Control/MissionTitleLabel
@onready var mission_objective_label: Label = $Control/MissionObjectiveLabel
@onready var character_label: Label = $Control/CharacterLabel
@onready var toast_label: Label = $Control/ToastLabel
@onready var subtitle_label: Label = $Control/SubtitleLabel
@onready var fade_rect: ColorRect = $Control/FadeRect

var _toast_timer: float = 0.0


func _ready() -> void:
	add_to_group("hud")
	prompt_label.visible = false
	info_panel.visible = false
	toast_label.visible = false
	subtitle_label.visible = false
	fade_rect.color.a = 0.0
	close_button.text = tr("menu_back")
	close_button.pressed.connect(hide_info)


func _process(delta: float) -> void:
	fps_label.text = "FPS: %d" % Engine.get_frames_per_second()
	if _toast_timer > 0.0:
		_toast_timer -= delta
		toast_label.modulate.a = clampf(_toast_timer, 0.0, 1.0)
		if _toast_timer <= 0.0:
			toast_label.visible = false


func set_chapter_title(title: String) -> void:
	chapter_label.text = title


func set_mission(title: String, objective: String) -> void:
	if title == "":
		mission_title_label.visible = false
		mission_objective_label.visible = false
		return
	mission_title_label.text = title
	mission_objective_label.text = objective
	mission_title_label.visible = true
	mission_objective_label.visible = true


func set_character_name(character_name: String) -> void:
	character_label.text = character_name


func show_toast(text: String) -> void:
	toast_label.text = text
	toast_label.modulate.a = 1.0
	toast_label.visible = true
	_toast_timer = 3.0


func show_subtitle(text: String) -> void:
	subtitle_label.text = text
	subtitle_label.visible = text != ""


func set_fade(alpha: float) -> void:
	fade_rect.color.a = clampf(alpha, 0.0, 1.0)


func set_letterbox(enabled: bool) -> void:
	$Control/LetterboxTop.visible = enabled
	$Control/LetterboxBottom.visible = enabled


func set_interact_prompt(prompt: String) -> void:
	prompt_label.text = prompt
	prompt_label.visible = prompt != ""


func show_info(title: String, body: String) -> void:
	info_title.text = title
	info_body.text = body
	info_panel.visible = true
	UIManager.set_cursor_needed("info", true)


func hide_info() -> void:
	info_panel.visible = false
	UIManager.set_cursor_needed("info", false)
