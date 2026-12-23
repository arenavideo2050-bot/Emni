extends Control
## Pause overlay. Must keep processing while the tree is paused —
## the scene root sets process_mode = ALWAYS.

@onready var resume_button: Button = $Dim/Center/VBox/ResumeButton
@onready var quit_button: Button = $Dim/Center/VBox/QuitButton


func _ready() -> void:
	resume_button.text = tr("pause_resume")
	quit_button.text = tr("pause_quit")
	resume_button.pressed.connect(UIManager.resume)
	quit_button.pressed.connect(_on_quit_to_menu)


func _on_quit_to_menu() -> void:
	SaveSystem.save_data()
	UIManager.resume()
	DialogueSystem.abort()
	CutscenePlayer.abort()
	UIManager.clear_cursor_requests()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://scenes/main/main_menu.tscn")
