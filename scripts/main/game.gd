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
@onready var combat_director: CombatDirector = $CombatDirector
@onready var traffic: TrafficDirector = $TrafficDirector
@onready var pursuit: PursuitDirector = $PursuitDirector
@onready var garage: SprayGarage = $Garage
@onready var dealer: CarDealer = $CarDealer
@onready var fare_stand: FareStand = $FareStand
@onready var tea_stall: TeaStall = $TeaStall
@onready var safehouse: Safehouse = $Safehouse
@onready var checkpost: PoliceCheckpost = $Checkpost
@onready var job_board: JobBoard = $JobBoard
@onready var time_of_day: TimeOfDay = $TimeOfDay
@onready var chop_shop: ChopShop = $ChopShop
@onready var patrol: PatrolSquad = $PatrolSquad
@onready var blackout: BlackoutDrill = $BlackoutDrill
@onready var metro_station: MetroStation = $MetroStation
@onready var rickshaw_ride: RickshawRide = $RickshawRide
@onready var delivery_job: DeliveryJob = $DeliveryJob
@onready var car_theft: CarTheft = $CarTheft
@onready var city_police: CityPolice = $CityPolice
@onready var traffic_signal: TrafficSignal = $TrafficSignal
@onready var bus_stop: BusStop = $BusStop
@onready var bus_stop_east: BusStop = $BusStopEast
@onready var owned_garage: OwnedGarage = $OwnedGarage
@onready var radio: RadioStation = $RadioStation
@onready var photo_mode: PhotoMode = $PhotoMode
@onready var weather: WeatherSystem = $Weather
@onready var ambient_life: AmbientLife = $AmbientLife
@onready var phone: PhoneUI = $PhoneUI
@onready var cover: CoverSystem = $CoverSystem
@onready var showroom: Showroom = $Showroom
@onready var interiors: InteriorBuilder = $Interiors

var _save_timer: float = 0.0
var _respawning: bool = false
var _combat_hint_shown: bool = false
var _drive_hint_shown: bool = false
var _weapon_hint_shown: bool = false
var _chase_hint_shown: bool = false
var _had_heat: bool = false


func _ready() -> void:
	# Phase 21: the sliders from last session are already in force.
	AudioManager.apply_saved_volumes()
	UIManager.register_pause_overlay(pause_overlay)
	UIManager.paused_changed.connect(_on_paused_changed)

	# Load the chapter the player was last in (fall back to 1952).
	if not ChapterManager.start_chapter(SaveSystem.get_current_chapter()):
		ChapterManager.start_chapter("chapter_1952")

	# Phase 8: cars and rickshaws for the chapter we are actually in.
	traffic.setup(ChapterManager.current_chapter_id)
	# Phase 10/11: the spray garage and the little car lot sit off the same road.
	garage.set_chapter(ChapterManager.current_chapter_id)
	dealer.set_chapter(ChapterManager.current_chapter_id)
	# Phase 12: side work on the same kerb — fares, tea and a place to rest.
	fare_stand.set_chapter(ChapterManager.current_chapter_id)
	tea_stall.set_chapter(ChapterManager.current_chapter_id)
	safehouse.set_chapter(ChapterManager.current_chapter_id)
	# Phase 15: a checkpost on the road into town.
	checkpost.set_chapter(ChapterManager.current_chapter_id)
	job_board.set_chapter(ChapterManager.current_chapter_id)
	# Phase 17: the yard, the foot patrol and the 2024 side work.
	chop_shop.set_chapter(ChapterManager.current_chapter_id)
	patrol.set_chapter(ChapterManager.current_chapter_id)
	blackout.set_chapter(ChapterManager.current_chapter_id)
	metro_station.set_chapter(ChapterManager.current_chapter_id)
	rickshaw_ride.set_chapter(ChapterManager.current_chapter_id)
	delivery_job.set_chapter(ChapterManager.current_chapter_id)
	# Phase 18: the car run and the city's paperwork.
	car_theft.set_chapter(ChapterManager.current_chapter_id)
	city_police.set_chapter(ChapterManager.current_chapter_id)
	# Phase 19: the crossing light and the two ends of the bus route.
	traffic_signal.set_chapter(ChapterManager.current_chapter_id)
	bus_stop_east.stop_index = 1
	bus_stop.set_chapter(ChapterManager.current_chapter_id)
	bus_stop_east.set_chapter(ChapterManager.current_chapter_id)
	# Phase 21: the cars the player owns, and the dial in the car.
	owned_garage.set_chapter(ChapterManager.current_chapter_id)
	radio.set_chapter(ChapterManager.current_chapter_id)
	weather.set_chapter(ChapterManager.current_chapter_id)
	ambient_life.set_chapter(ChapterManager.current_chapter_id)
	showroom.set_chapter(ChapterManager.current_chapter_id)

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
	_connect_combat()
	MissionSystem.start_or_resume()

	CharacterSystem.character_changed.connect(hud.set_character_name)
	var saved_character := SaveSystem.get_current_character()
	if CharacterSystem.is_character_for_chapter(saved_character, ChapterManager.current_chapter_id):
		CharacterSystem.apply_character(saved_character)
	else:
		CharacterSystem.apply_character(str(ChapterManager.current_chapter.get("playable_character", "student_01")))

	hud.set_chapter_title(ChapterManager.get_display_title())
	_apply_chapter_lighting(ChapterManager.current_chapter_id)
	time_of_day.configure(sun, world_environment.environment)
	# Phase 22: weather scales the clock's light, never writes it.
	weather.configure(world_environment.environment, time_of_day)
	weather.set_player(player)
	ambient_life.configure(weather)
	phone.bind(radio, photo_mode, time_of_day, weather, pursuit)
	# Phase 23: walls to hide behind and three machines on the pads.
	cover.bind(player)
	interiors.bind(player)
	time_of_day.set_chapter(ChapterManager.current_chapter_id)
	blackout.configure(time_of_day)
	_apply_quality()
	AudioManager.start_ambience()
	AudioManager.play_music("res://assets/audio/music/%s.wav" % _chapter_music())
	UIManager.clear_cursor_requests()
	# Browsers only allow capture after a click (see third_person_camera).
	if not InputManager.touch_mode and not OS.has_feature("web"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# A short fly-in the first time the player arrives in a chapter
	# (the cutscene is declared in the chapter data).
	var missions: Array = ChapterManager.get_missions()
	var intro := str(ChapterManager.current_chapter.get("intro_cutscene", ""))
	if intro != "" and not missions.is_empty() \
			and SaveSystem.get_active_mission() == [str(missions[0]), 0] \
			and player.position.distance_to(ChapterManager.get_spawn_position()) < 0.6:
		CutscenePlayer.play(intro)


## Phase 15: every era gets its own synthesized theme
## (see tools/generate_music.py).
func _chapter_music() -> String:
	match ChapterManager.current_chapter_id:
		"chapter_1971":
			return "camp_1971"
		"chapter_1970":
			return "election_1970"
		"chapter_2024":
			return "city_2024"
		_:
			return "dhaka_morning"


## Phase 16: two stars and the score switches to the tension theme; the
## chapter's own theme comes back when the heat dies down.
func _update_music_for_heat() -> void:
	# The player's own dial wins for a while after they tune it.
	if radio != null and radio.override_active():
		return
	var track := "chase_theme" if int(pursuit.wanted_level) >= 2 else _chapter_music()
	var path := "res://assets/audio/music/%s.wav" % track
	if AudioManager.current_music_path() != path:
		AudioManager.play_music(path)


## Phase 5 lighting: 1952 is a bright noon; the 1971 camp is
## golden-hour, dustier and dimmer.
func _apply_chapter_lighting(chapter_id: String) -> void:
	var env := world_environment.environment
	if chapter_id == "chapter_1971":
		sun.light_color = Color(1.0, 0.82, 0.6)
		sun.light_energy = 0.95
		env.fog_density = 0.016
		env.ambient_light_energy = 0.55
	elif chapter_id == "chapter_1969":
		# Late-afternoon amber: the uprising's long hot afternoons.
		sun.light_color = Color(1.0, 0.86, 0.66)
		sun.light_energy = 1.0
		env.fog_density = 0.008
		env.ambient_light_energy = 0.55
	elif chapter_id == "chapter_2024":
		# Modern Dhaka: bright, a little smoggy.
		sun.light_color = Color(1.0, 0.95, 0.86)
		sun.light_energy = 1.1
		env.fog_density = 0.006
		env.ambient_light_energy = 0.6
	elif chapter_id == "chapter_1970":
		# Winter haze, pale and dry, over a city queuing to vote.
		sun.light_color = Color(1.0, 0.93, 0.82)
		sun.light_energy = 1.05
		env.fog_density = 0.005
		env.ambient_light_energy = 0.62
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


## Phase 7: the HUD mirrors CombatSystem, and the director reports
## how many fighters of the current encounter are still standing.
func _connect_combat() -> void:
	if not CombatSystem.health_changed.is_connected(hud.set_health):
		CombatSystem.health_changed.connect(hud.set_health)
	if not CombatSystem.armor_changed.is_connected(hud.set_armor):
		CombatSystem.armor_changed.connect(hud.set_armor)
	if not CombatSystem.money_changed.is_connected(hud.set_money):
		CombatSystem.money_changed.connect(hud.set_money)
	if not CombatSystem.player_damaged.is_connected(_on_player_damaged):
		CombatSystem.player_damaged.connect(_on_player_damaged)
	if not CombatSystem.player_died.is_connected(_on_player_died):
		CombatSystem.player_died.connect(_on_player_died)
	if not MissionSystem.objective_progress.is_connected(hud.set_objective_progress):
		MissionSystem.objective_progress.connect(hud.set_objective_progress)
	if not combat_director.encounter_changed.is_connected(hud.set_encounter):
		combat_director.encounter_changed.connect(hud.set_encounter)
	var combat := player.combat
	if combat != null and not combat.weapon_changed.is_connected(_on_weapon_changed):
		combat.weapon_changed.connect(_on_weapon_changed)
	if combat != null and not combat.shot_fired.is_connected(_on_shot_fired):
		combat.shot_fired.connect(_on_shot_fired)
	if combat != null:
		hud.set_weapon_state(combat.weapon_kind, combat.ammo)
	if not pursuit.wanted_changed.is_connected(_on_wanted_changed):
		pursuit.wanted_changed.connect(_on_wanted_changed)
	hud.set_wanted(pursuit.wanted_level)
	CombatSystem.sync_from_save()
	hud.set_health(CombatSystem.health, CombatSystem.get_max_health())
	hud.set_armor(CombatSystem.armor, CombatSystem.get_max_armor())
	hud.set_money(CombatSystem.money)


func _on_player_damaged(_amount: float) -> void:
	hud.flash_damage()


## Phase 9: shooting from a car in public raises heat. Gunplay on foot
## against the mission's fighters does not, so a firefight never turns
## into an accidental chase.
func _on_shot_fired(_kind: String) -> void:
	if player.is_driving():
		pursuit.raise_heat(1)


func _on_wanted_changed(level: int) -> void:
	hud.set_wanted(level)
	if level > 0:
		_had_heat = true
		AudioManager.play_radio()
		if not _chase_hint_shown:
			_chase_hint_shown = true
			hud.show_toast(tr("hud_chase_hint"))
	elif _had_heat:
		_had_heat = false
		hud.show_toast(tr("hud_wanted_cleared"))


## Phase 8: the HUD keeps the firearm and ammo readout in sync.
func _on_weapon_changed(kind: String, ammo: int) -> void:
	hud.set_weapon_state(kind, ammo)
	if ammo > 0 and not _weapon_hint_shown:
		_weapon_hint_shown = true
		hud.show_toast(tr("hud_weapon_hint"))


## Knocked out: black out, wake up at the chapter spawn point and let
## the current mission stage start over (CombatDirector respawns it).
func _on_player_died() -> void:
	if _respawning:
		return
	_respawning = true
	# Being knocked out behind the wheel puts you back on your feet, and
	# the patrol loses interest while you are down.
	pursuit.clear()
	var wheel := player.current_vehicle()
	if wheel != null and wheel.has_method("exit"):
		wheel.call("exit")
	player.set_input_locked(true)
	hud.show_death(tr("hud_player_down"))
	await get_tree().create_timer(1.2).timeout
	hud.set_fade(1.0)
	await get_tree().create_timer(0.5).timeout
	player.global_position = ChapterManager.get_spawn_position()
	player.velocity = Vector3.ZERO
	CombatSystem.respawn()
	MissionSystem.restart_active_stage()
	hud.hide_death()
	hud.show_toast(tr("hud_respawn"))
	await get_tree().create_timer(0.3).timeout
	hud.set_fade(0.0)
	player.set_input_locked(false)
	_respawning = false


func _process(delta: float) -> void:
	hud.point_to(marker, player, marker.visible and not CutscenePlayer.is_playing \
		and not DialogueSystem.is_active)
	var wheel := player.current_vehicle()
	if wheel != null and wheel.has_method("kmh"):
		hud.set_vehicle_speed(int(wheel.call("kmh")))
		if not _drive_hint_shown and ChapterManager.current_chapter_id == "chapter_1952":
			_drive_hint_shown = true
			hud.show_toast(tr("hud_drive_hint"))
	else:
		hud.set_vehicle_speed(-1)
	_update_music_for_heat()
	_save_timer += delta
	if _save_timer >= SAVE_INTERVAL:
		_save_timer = 0.0
		_save_now()


func _on_stage_changed(stage: Dictionary) -> void:
	var pos: Array = stage.get("marker_position", [0.0, 0.0, 0.0])
	if pos.size() == 3:
		marker.position = Vector3(float(pos[0]), 0.0, float(pos[2]))
		marker.visible = true
	var stage_type := str(stage.get("type", ""))
	if (stage_type == "eliminate" or stage_type == "survive") and not _combat_hint_shown:
		_combat_hint_shown = true
		hud.show_toast(tr("hud_attack_hint"))


func _on_mission_completed(mission_id: String) -> void:
	marker.visible = false
	hud.show_toast(tr("mission_complete") % MissionSystem.get_mission_title(mission_id))
	_unlock_next_chapter(mission_id)


## Phase 13: the last mission of a chapter unlocks the next one, so the
## chapter select follows the story instead of everything being open.
func _unlock_next_chapter(mission_id: String) -> void:
	var missions: Array = ChapterManager.get_missions()
	if missions.is_empty() or str(missions[missions.size() - 1]) != mission_id:
		return
	var next := str(ChapterManager.current_chapter.get("next_chapter", ""))
	if next != "":
		SaveSystem.unlock_chapter(next)


func _save_now() -> void:
	SaveSystem.set_player_position(player.position)
	SaveSystem.add_play_time(SAVE_INTERVAL)
	SaveSystem.save_data()


func _on_paused_changed(is_paused: bool) -> void:
	if is_paused:
		_save_now()
