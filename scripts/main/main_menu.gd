extends Control
## Main menu: Continue / New Game / Settings / Credits.
## Applies saved locale + audio volumes on start and persists any
## change immediately. No game scene is loaded here, so the menu is
## cheap to open on low-end Android devices.

@onready var title_label: Label = $Center/VBox/TitleLabel
@onready var subtitle_label: Label = $Center/VBox/SubtitleLabel
@onready var continue_button: Button = $Center/VBox/ContinueButton
@onready var new_game_button: Button = $Center/VBox/NewGameButton
@onready var settings_button: Button = $Center/VBox/SettingsButton
@onready var credits_button: Button = $Center/VBox/CreditsButton
@onready var settings_panel: PanelContainer = $SettingsPanel
@onready var credits_panel: PanelContainer = $CreditsPanel
@onready var master_slider: HSlider = $SettingsPanel/Margin/VBox/MasterRow/MasterSlider
@onready var music_slider: HSlider = $SettingsPanel/Margin/VBox/MusicRow/MusicSlider
@onready var sfx_slider: HSlider = $SettingsPanel/Margin/VBox/SFXRow/SFXSlider
@onready var language_option: OptionButton = $SettingsPanel/Margin/VBox/LanguageRow/LanguageOption
@onready var settings_back: Button = $SettingsPanel/Margin/VBox/BackButton
@onready var credits_back: Button = $CreditsPanel/Margin/VBox/BackButton


func _ready() -> void:
	_apply_saved_settings()
	_refresh_texts()
	continue_button.visible = SaveSystem.has_save_file()
	settings_panel.visible = false
	credits_panel.visible = false

	continue_button.pressed.connect(_start_game)
	new_game_button.pressed.connect(_on_new_game)
	settings_button.pressed.connect(func() -> void: settings_panel.visible = true)
	credits_button.pressed.connect(func() -> void: credits_panel.visible = true)
	settings_back.pressed.connect(func() -> void: settings_panel.visible = false)
	credits_back.pressed.connect(func() -> void: credits_panel.visible = false)

	master_slider.value_changed.connect(func(db: float) -> void: _set_volume("Master", "master_volume_db", db))
	music_slider.value_changed.connect(func(db: float) -> void: _set_volume("Music", "music_volume_db", db))
	sfx_slider.value_changed.connect(func(db: float) -> void: _set_volume("SFX", "sfx_volume_db", db))
	language_option.item_selected.connect(_on_language_selected)


func _apply_saved_settings() -> void:
	var locale := str(SaveSystem.get_setting("locale", "en"))
	TranslationServer.set_locale(locale)
	AudioManager.set_volume_db("Master", float(SaveSystem.get_setting("master_volume_db", 0.0)))
	AudioManager.set_volume_db("Music", float(SaveSystem.get_setting("music_volume_db", 0.0)))
	AudioManager.set_volume_db("SFX", float(SaveSystem.get_setting("sfx_volume_db", 0.0)))
	master_slider.value = float(SaveSystem.get_setting("master_volume_db", 0.0))
	music_slider.value = float(SaveSystem.get_setting("music_volume_db", 0.0))
	sfx_slider.value = float(SaveSystem.get_setting("sfx_volume_db", 0.0))
	language_option.select(1 if locale == "bn" else 0)


func _refresh_texts() -> void:
	title_label.text = tr("game_title")
	subtitle_label.text = tr("game_subtitle")
	continue_button.text = tr("menu_continue")
	new_game_button.text = tr("menu_new_game")
	settings_button.text = tr("menu_settings")
	credits_button.text = tr("menu_credits")
	settings_back.text = tr("menu_back")
	credits_back.text = tr("menu_back")


func _set_volume(bus: String, setting_key: String, db: float) -> void:
	AudioManager.set_volume_db(bus, db)
	SaveSystem.set_setting(setting_key, db)
	SaveSystem.save_data()


func _on_language_selected(index: int) -> void:
	var locale := "bn" if index == 1 else "en"
	TranslationServer.set_locale(locale)
	SaveSystem.set_setting("locale", locale)
	SaveSystem.save_data()
	_refresh_texts()


func _on_new_game() -> void:
	SaveSystem.reset_progress()
	SaveSystem.save_data()
	_start_game()


func _start_game() -> void:
	get_tree().change_scene_to_file("res://scenes/main/game.tscn")
