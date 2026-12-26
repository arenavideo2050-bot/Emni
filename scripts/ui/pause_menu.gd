extends Control
## Pause overlay. Must keep processing while the tree is paused —
## the scene root sets process_mode = ALWAYS.

@onready var resume_button: Button = $Dim/Center/VBox/ResumeButton
@onready var quit_button: Button = $Dim/Center/VBox/QuitButton
@onready var master_slider: HSlider = $Dim/Center/VBox/MasterRow/MasterSlider
@onready var music_slider: HSlider = $Dim/Center/VBox/MusicRow/MusicSlider
@onready var sfx_slider: HSlider = $Dim/Center/VBox/SfxRow/SfxSlider


func _ready() -> void:
	resume_button.text = tr("pause_resume")
	quit_button.text = tr("pause_quit")
	resume_button.pressed.connect(UIManager.resume)
	quit_button.pressed.connect(_on_quit_to_menu)
	# Phase 21: the sound sliders, remembered between sessions.
	master_slider.value = float(SaveSystem.get_setting("master_volume", 0.9))
	music_slider.value = float(SaveSystem.get_setting("music_volume", 0.65))
	sfx_slider.value = float(SaveSystem.get_setting("sfx_volume", 0.9))
	master_slider.value_changed.connect(_on_volume_changed.bind("master_volume", "Master"))
	music_slider.value_changed.connect(_on_volume_changed.bind("music_volume", "Music"))
	sfx_slider.value_changed.connect(_on_volume_changed.bind("sfx_volume", "SFX"))


func _on_volume_changed(value: float, setting_key: String, bus: String) -> void:
	SaveSystem.set_setting(setting_key, clampf(value, 0.0, 1.0))
	AudioManager.set_bus_volume_linear(bus, value)


func _on_quit_to_menu() -> void:
	SaveSystem.save_data()
	UIManager.resume()
	DialogueSystem.abort()
	CutscenePlayer.abort()
	UIManager.clear_cursor_requests()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://scenes/main/main_menu.tscn")
