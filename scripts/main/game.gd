extends Node3D
## Game scene controller (Phase 2): loads the chapter, initializes
## the mission chain, applies the saved character, wires HUD / pause /
## marker / toast signals, and persists progress periodically.

const SAVE_INTERVAL: float = 15.0

@onready var player: PlayerController = $Player
@onready var world: WorldBuilder = $World
@onready var hud: HUD = $HUD
@onready var marker: MissionMarker = $MissionMarker
@onready var pause_overlay: Control = $PauseOverlay
@onready var sun: DirectionalLight3D = $Sun
@onready var world_environment: WorldEnvironment = $WorldEnvironment
@onready var dust_motes: CPUParticles3D = $DustMotes

var _save_timer: float = 0.0


func _ready() -> void:
	UIManager.register_pause_overlay(pause_overlay)
	UIManager.paused_changed.connect(_on_paused_changed)

	# Load the chapter the player was last in (fall back to 1952).
	if not ChapterManager.start_chapter(SaveSystem.get_current_chapter()):
		ChapterManager.start_chapter("chapter_1952")

	player.position = SaveSystem.get_player_position()
	player.interact_prompt_changed.connect(hud.set_interact_prompt)
	world.info_requested.connect(hud.show_info)
	world.cutscene_requested.connect(CutscenePlayer.play)
	# Both ends are autoloads, so the link outlives this scene.
	if not CutscenePlayer.finished.is_connected(MissionSystem.notify_cutscene_finished):
		CutscenePlayer.finished.connect(MissionSystem.notify_cutscene_finished)

	MissionSystem.load_chapter_missions(ChapterManager.current_chapter_id)
	MissionSystem.objective_changed.connect(hud.set_mission)
	MissionSystem.stage_changed.connect(_on_stage_changed)
	MissionSystem.mission_completed.connect(_on_mission_completed)
	MissionSystem.start_or_resume()

	CharacterSystem.character_changed.connect(hud.set_character_name)
	var saved_character := SaveSystem.get_current_character()
	if CharacterSystem.is_character_for_chapter(saved_character, ChapterManager.current_chapter_id):
		CharacterSystem.apply_character(saved_character)
	else:
		CharacterSystem.apply_character(str(ChapterManager.current_chapter.get("playable_character", "student_01")))

	hud.set_chapter_title(ChapterManager.get_display_title())
	_apply_chapter_lighting(ChapterManager.current_chapter_id)
	_apply_quality()
	AudioManager.start_ambience()
	AudioManager.play_music("res://assets/audio/music/%s.wav"
		% ("camp_1971" if ChapterManager.current_chapter_id == "chapter_1971" else "dhaka_morning"))
	UIManager.clear_cursor_requests()
	# Browsers only allow capture after a click (see third_person_camera).
	if not InputManager.touch_mode and not OS.has_feature("web"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# A short fly-in the first time the player arrives in 1952.
	if ChapterManager.current_chapter_id == "chapter_1952" \
			and SaveSystem.get_active_mission() == ["mission_01", 0] \
			and player.position.distance_to(ChapterManager.get_spawn_position()) < 0.6:
		CutscenePlayer.play("intro_1952")


## Phase 5 lighting: 1952 is a bright noon; the 1971 camp is
## golden-hour, dustier and dimmer.
func _apply_chapter_lighting(chapter_id: String) -> void:
	var env := world_environment.environment
	if chapter_id == "chapter_1971":
		sun.light_color = Color(1.0, 0.82, 0.6)
		sun.light_energy = 0.95
		env.fog_density = 0.016
		env.ambient_light_energy = 0.55
	else:
		sun.light_color = Color(1.0, 0.9, 0.74)
		sun.light_energy = 1.15
		env.fog_density = 0.0025
		env.ambient_light_energy = 0.5


## Phase 6 quality presets. "auto" resolves to Medium on touch
## devices and High on PC. Controls shadows, dust density and fog
## distance — the three biggest costs in this scene.
func _apply_quality() -> void:
	var quality := str(SaveSystem.get_setting("quality", "auto"))
	if quality == "auto":
		quality = "medium" if InputManager.touch_mode else "high"
	var env := world_environment.environment
	match quality:
		"low":
			sun.shadow_enabled = false
			dust_motes.visible = false
			env.fog_density *= 0.6
		"medium":
			sun.shadow_enabled = true
			dust_motes.visible = true
			dust_motes.amount = 40
		"high":
			sun.shadow_enabled = true
			dust_motes.visible = true
			dust_motes.amount = 80


func _process(delta: float) -> void:
	hud.point_to(marker, player, marker.visible and not CutscenePlayer.is_playing \
		and not DialogueSystem.is_active)
	_save_timer += delta
	if _save_timer >= SAVE_INTERVAL:
		_save_timer = 0.0
		_save_now()


func _on_stage_changed(stage: Dictionary) -> void:
	var pos: Array = stage.get("marker_position", [0.0, 0.0, 0.0])
	if pos.size() == 3:
		marker.position = Vector3(float(pos[0]), 0.0, float(pos[2]))
		marker.visible = true


func _on_mission_completed(mission_id: String) -> void:
	marker.visible = false
	hud.show_toast(tr("mission_complete") % MissionSystem.get_mission_title(mission_id))


func _save_now() -> void:
	SaveSystem.set_player_position(player.position)
	SaveSystem.add_play_time(SAVE_INTERVAL)
	SaveSystem.save_data()


func _on_paused_changed(is_paused: bool) -> void:
	if is_paused:
		_save_now()
