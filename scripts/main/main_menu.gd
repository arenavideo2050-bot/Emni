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
@onready var chapter_button: Button = $Center/VBox/ChapterButton
@onready var settings_panel: PanelContainer = $SettingsPanel
@onready var credits_panel: PanelContainer = $CreditsPanel
@onready var chapter_panel: PanelContainer = $ChapterPanel
@onready var chapter_list: VBoxContainer = $ChapterPanel/Margin/VBox/ListBox
@onready var chapter_back: Button = $ChapterPanel/Margin/VBox/BackButton
@onready var master_slider: HSlider = $SettingsPanel/Margin/VBox/MasterRow/MasterSlider
@onready var music_slider: HSlider = $SettingsPanel/Margin/VBox/MusicRow/MusicSlider
@onready var sfx_slider: HSlider = $SettingsPanel/Margin/VBox/SFXRow/SFXSlider
@onready var language_option: OptionButton = $SettingsPanel/Margin/VBox/LanguageRow/LanguageOption
@onready var quality_option: OptionButton = $SettingsPanel/Margin/VBox/QualityRow/QualityOption
@onready var settings_back: Button = $SettingsPanel/Margin/VBox/BackButton
@onready var credits_back: Button = $CreditsPanel/Margin/VBox/BackButton


func _ready() -> void:
	_apply_saved_settings()
	AudioManager.play_music("res://assets/audio/music/dhaka_morning.wav")
	_refresh_texts()
	_style_buttons()
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_label.custom_minimum_size.x = 600.0
	continue_button.visible = SaveSystem.has_save_file()
	settings_panel.visible = false
	credits_panel.visible = false
	chapter_panel.visible = false

	continue_button.pressed.connect(_start_game)
	new_game_button.pressed.connect(_on_new_game)
	chapter_button.pressed.connect(_open_chapter_select)
	settings_button.pressed.connect(func() -> void: settings_panel.visible = true)
	credits_button.pressed.connect(func() -> void: credits_panel.visible = true)
	settings_back.pressed.connect(func() -> void: settings_panel.visible = false)
	credits_back.pressed.connect(func() -> void: credits_panel.visible = false)
	chapter_back.pressed.connect(func() -> void: chapter_panel.visible = false)

	master_slider.value_changed.connect(func(db: float) -> void: _set_volume("Master", "master_volume_db", db))
	music_slider.value_changed.connect(func(db: float) -> void: _set_volume("Music", "music_volume_db", db))
	sfx_slider.value_changed.connect(func(db: float) -> void: _set_volume("SFX", "sfx_volume_db", db))
	language_option.item_selected.connect(_on_language_selected)
	quality_option.item_selected.connect(_on_quality_selected)


func _apply_saved_settings() -> void:
	var locale := str(SaveSystem.get_setting("locale", "bn"))
	TranslationServer.set_locale(locale)
	AudioManager.set_volume_db("Master", float(SaveSystem.get_setting("master_volume_db", 0.0)))
	AudioManager.set_volume_db("Music", float(SaveSystem.get_setting("music_volume_db", 0.0)))
	AudioManager.set_volume_db("SFX", float(SaveSystem.get_setting("sfx_volume_db", 0.0)))
	master_slider.value = float(SaveSystem.get_setting("master_volume_db", 0.0))
	music_slider.value = float(SaveSystem.get_setting("music_volume_db", 0.0))
	sfx_slider.value = float(SaveSystem.get_setting("sfx_volume_db", 0.0))
	language_option.select(1 if locale == "bn" else 0)
	quality_option.select(["auto", "low", "medium", "high"].find(str(SaveSystem.get_setting("quality", "auto"))))


func _refresh_texts() -> void:
	title_label.text = tr("game_title")
	subtitle_label.text = tr("game_subtitle")
	continue_button.text = tr("menu_continue")
	new_game_button.text = tr("menu_new_game")
	settings_button.text = tr("menu_settings")
	credits_button.text = tr("menu_credits")
	chapter_button.text = tr("menu_chapters")
	settings_back.text = tr("menu_back")
	credits_back.text = tr("menu_back")
	chapter_back.text = tr("menu_back")


## Solid, rounded, finger-sized buttons over the painted backdrop.
func _style_buttons() -> void:
	var looks := {"normal": Color(0.05, 0.22, 0.16, 0.92), "hover": Color(0.1, 0.36, 0.26, 0.96),
		"pressed": Color(0.62, 0.14, 0.12, 1.0), "focus": Color(0, 0, 0, 0)}
	for button: Button in [continue_button, new_game_button, chapter_button, settings_button, credits_button]:
		for state in looks:
			var style := StyleBoxFlat.new()
			style.bg_color = looks[state]
			style.set_corner_radius_all(14)
			style.set_border_width_all(2)
			style.border_color = Color(0.95, 0.76, 0.3, 0.85)
			button.add_theme_stylebox_override(state, style)
		button.add_theme_font_size_override("font_size", 28)
		button.custom_minimum_size = Vector2(360, 64)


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


func _on_quality_selected(index: int) -> void:
	var quality: String = ["auto", "low", "medium", "high"][clampi(index, 0, 3)]
	SaveSystem.set_setting("quality", quality)
	SaveSystem.save_data()


func _on_new_game() -> void:
	SaveSystem.reset_progress()
	SaveSystem.save_data()
	_start_game()


func _open_chapter_select() -> void:
	for child in chapter_list.get_children():
		child.queue_free()
	var dir := DirAccess.open("res://data/chapters/")
	if dir == null:
		chapter_panel.visible = true
		return
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if file_name.ends_with(".json"):
			var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/chapters/" + file_name))
			if typeof(data) == TYPE_DICTIONARY:
				var chapter_id := str(data.get("chapter_id", ""))
				var button := Button.new()
				button.custom_minimum_size = Vector2(320, 48)
				var title := str(data.get("title_bn" if TranslationServer.get_locale().begins_with("bn") else "title", chapter_id))
				button.text = "%s — %s" % [str(data.get("year", "?")), title]
				button.disabled = not SaveSystem.is_chapter_unlocked(chapter_id)
				button.pressed.connect(_on_chapter_selected.bind(chapter_id, data))
				chapter_list.add_child(button)
		file_name = dir.get_next()
	dir.list_dir_end()
	chapter_panel.visible = true


func _on_chapter_selected(chapter_id: String, data: Dictionary) -> void:
	SaveSystem.set_current_chapter(chapter_id)
	SaveSystem.clear_active_mission()
	var spawn: Array = data.get("spawn", [0.0, 0.5, 8.0])
	if spawn.size() == 3:
		SaveSystem.set_player_position(Vector3(float(spawn[0]), float(spawn[1]), float(spawn[2])))
	SaveSystem.save_data()
	_start_game()


func _start_game() -> void:
	get_tree().change_scene_to_file("res://scenes/main/game.tscn")
