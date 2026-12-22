extends Node3D
## Game scene controller: loads the current chapter, places the
## player, wires HUD / pause / info signals, and persists progress
## periodically, on pause, and on quit.

const SAVE_INTERVAL: float = 15.0

@onready var player: PlayerController = $Player
@onready var world: WorldBuilder = $World
@onready var hud: HUD = $HUD
@onready var pause_overlay: Control = $PauseOverlay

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
	hud.set_chapter_title(ChapterManager.get_display_title())

	if not InputManager.touch_mode:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(delta: float) -> void:
	_save_timer += delta
	if _save_timer >= SAVE_INTERVAL:
		_save_timer = 0.0
		_save_now()


func _save_now() -> void:
	SaveSystem.set_player_position(player.position)
	SaveSystem.add_play_time(SAVE_INTERVAL)
	SaveSystem.save_data()


func _on_paused_changed(is_paused: bool) -> void:
	if is_paused:
		_save_now()
