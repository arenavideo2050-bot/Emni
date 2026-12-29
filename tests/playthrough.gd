extends Node
## Bot playthrough: boots the real menu and game scenes, then finishes
## every mission of both chapters through the same input path a player
## uses (InputManager interact -> nearest Interactable -> dialogue /
## cutscene). Teleports between targets; does not test pathfinding.
##   godot --headless --path . res://tests/playthrough.tscn
## WARNING: resets the local save.

const GAME := preload("res://scenes/main/game.tscn")
const MENU := preload("res://scenes/main/main_menu.tscn")

var _failures := 0


func _ready() -> void:
	SaveSystem.reset_progress()
	for locale in ["en", "bn"]:
		TranslationServer.set_locale(locale)
		for key in ["menu_new_game", "mission_01_title", "dlg_abdul_1", "cut_1952_1"]:
			_check(tr(key) != key, "%s translation for %s" % [locale, key])

	_check_all_strings()

	var menu: Node = MENU.instantiate()
	add_child(menu)
	await _frames(3)
	_check(menu.get_script() != null and menu.new_game_button.pressed.get_connections().size() > 0,
		"main menu buttons are connected")
	menu.queue_free()
	await _frames(2)

	await _play_chapter("chapter_1952")
	await _play_chapter("chapter_1969")
	await _play_chapter("chapter_1970")
	await _play_chapter("chapter_1971")
	await _play_chapter("chapter_2024")

	print("PLAYTHROUGH: %d failures" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


## Every CSV row must survive import in full (catches unquoted commas).
func _check_all_strings() -> void:
	for locale in ["en", "bn"]:
		TranslationServer.set_locale(locale)
		var file := FileAccess.open("res://localization/%s.csv" % locale, FileAccess.READ)
		file.get_csv_line()  # header
		while not file.eof_reached():
			var row := file.get_csv_line()
			if row.size() < 2:
				continue
			_check(row.size() == 2, "%s.csv %s has an unquoted comma" % [locale, row[0]])
			_check(tr(row[0]) == row[1].c_unescape(), "%s string %s matches CSV" % [locale, row[0]])


func _play_chapter(chapter_id: String) -> void:
	SaveSystem.set_current_chapter(chapter_id)
	SaveSystem.clear_active_mission()
	var chapter: Dictionary = ChapterManager.load_chapter_data(chapter_id)
	var spawn: Array = chapter.get("spawn", [0.0, 0.5, 8.0])
	SaveSystem.set_player_position(Vector3(spawn[0], spawn[1], spawn[2]))
	var game: Node = GAME.instantiate()
	add_child(game)
	await _frames(10)
	if chapter_id == "chapter_1952":
		_check(CutscenePlayer.is_playing, "1952 intro plays on a new game")
	CutscenePlayer.skip()
	_check(game.player.global_position.y > -1.0, chapter_id + ": player stands on the ground")
	if chapter_id == "chapter_1952":
		await _check_driving(game)
		await _check_spray(game)
		await _check_chop_shop(game)
		await _check_upgrades(game)
		await _check_weapon_pickup(game)
		await _check_drive_by(game)
		await _check_characters(game)
		await _check_cover(game)
		await _check_showroom(game)
		await _check_wet_roads(game)
		await _check_interiors(game)
	elif chapter_id == "chapter_1969":
		_check(get_tree().get_nodes_in_group("placard_1969").size() >= 2,
			"the eleven-point placards stand in 1969")
		_check(get_tree().get_nodes_in_group("interactable").size() >= 6,
			"the 1969 crowd and props are interactable")
	elif chapter_id == "chapter_1970":
		_check(get_tree().get_nodes_in_group("poster_1970").size() >= 2,
			"the election posters stand in 1970")
		_check(get_tree().get_nodes_in_group("polling_station").size() == 1,
			"a polling station waits in 1970")
		_check(AudioManager.current_music_path().ends_with("election_1970.wav"),
			"1970 plays its own theme")
	elif chapter_id == "chapter_1971":
		await _check_helicopter(game)
		await _check_job_board(game)
		await _check_owned_cars(game)
		await _check_radio(game)
		await _check_photo_mode(game)
		await _check_weather(game)
		await _check_phone(game)
		await _check_sights(game)
		await _check_search(game)
		await _check_ambient_life(game)
		await _check_blackout(game)
		await _check_patrol(game)
		await _check_theft(game)
		await _check_boat(game)
		await _check_far_bank(game)
		await _check_ferry(game)
		await _check_heat_five(game)
		await _check_archive(game)
	else:
		_check(get_tree().get_nodes_in_group("skyline_2024").size() >= 4,
			"modern towers stand in 2024")
		_check(get_tree().get_nodes_in_group("billboard_2024").size() == 1,
			"the billboard stands in 2024")
		_check(AudioManager.current_music_path().ends_with("city_2024.wav"),
			"2024 plays its own theme")
		var clock_hour: float = float(game.time_of_day.hour)
		await _frames(90)
		_check(float(game.time_of_day.hour) > clock_hour, "the day/night clock is running")
		await _check_metro(game)
		await _check_rickshaw(game)
		await _check_delivery(game)
		await _check_city_police(game)
		await _check_city_extras(game)
		await _check_traffic_rules(game)
		await _check_traffic_lanes(game)
		await _check_heist(game)
		await _check_guns(game)
		await _check_car_feedback(game)

	_check(not game.hud.get_node("Control/LetterboxTop").visible, "letterbox hidden in gameplay")
	_check(game.hud.chapter_label.visible and game.hud.mission_title_label.visible, "HUD shows chapter and mission")

	for mission_id in chapter.get("missions", []):
		var guard := 0
		while not SaveSystem.is_mission_complete(mission_id) and guard < 6:
			guard += 1
			_check(MissionSystem.active_mission_id == mission_id, "%s is the active mission" % mission_id)
			await _do_stage(game, MissionSystem._active_stage())
		_check(SaveSystem.is_mission_complete(mission_id), "%s completes" % mission_id)
		if not SaveSystem.is_mission_complete(mission_id):
			break
		print("OK mission " + str(mission_id))
		game.hud.hide_info()
	game.queue_free()
	await _frames(3)


func _do_stage(game: Node, stage: Dictionary) -> void:
	if stage.is_empty():
		return
	var marker: Array = stage.get("marker_position", [0.0, 0.0, 0.0])
	var target := Vector3(marker[0], 0.5, marker[2])
	var type := str(stage.get("type", ""))
	if type == "eliminate":
		await _fight(game)
		return
	if type == "survive":
		await _hold_out(float(stage.get("duration", 10.0)))
		return
	if type == "escape":
		await _evade(float(stage.get("duration", 12.0)))
		return
	if type == "reach":
		# Approach from the front (+Z) so walls do not push the bot away.
		game.player.global_position = target + Vector3(0, 0, float(stage.get("radius", 3.0)) - 0.2)
		await _frames(10)
		return
	if type == "talk":
		var npc := _npc_for_effect(str(stage.get("effect", "")))
		_check(npc != null, "an NPC offers " + str(stage.get("effect", "")))
		if npc == null:
			return
		npc.set_talking(true)  # stop wandering while the bot walks up
		target = npc.global_position + Vector3(0, 0.5, 1.0)
	else:
		target += Vector3(0, 0, 1.0 if str(stage.get("target", "")) != "notice_board" else -1.0)
	await get_tree().create_timer(0.3).timeout  # dialogue re-trigger guard
	game.player.global_position = target
	await _frames(5)
	InputManager.interact_pressed = true
	await _frames(5)
	var steps := 0
	while DialogueSystem.is_active and steps < 20:
		steps += 1
		var box: Node = game.get_node("DialogueUI").choices_box
		if box.visible:
			_check(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED, "mouse is free for choices")
			DialogueSystem.choose(0)
		else:
			DialogueSystem.advance()
		await _frames(2)
	# Phase 24: a target that takes real time (cracking a safe) needs the bot
	# to stand there while the work finishes.
	var stage_target := str(stage.get("target", ""))
	var hold := 0.0
	while hold < 5.0:
		var now: Dictionary = MissionSystem.get_active_stage()
		if now.is_empty() or str(now.get("type", "")) != "interact" \
				or str(now.get("target", "")) != stage_target:
			break
		await get_tree().create_timer(0.25).timeout
		hold += 0.25
	var waited := 0.0
	while CutscenePlayer.is_playing and waited < 60.0:
		await get_tree().create_timer(0.5).timeout
		waited += 0.5
	await _frames(5)


## Phase 8: the 1952 streets have moving traffic plus a parked car the
## bot can drive and leave again through the normal interact path.
func _check_driving(game: Node) -> void:
	var traffic: Array = get_tree().get_nodes_in_group("vehicle")
	_check(traffic.size() >= 3, "street traffic is running in 1952")
	var parked: DriveableVehicle = null
	for node in traffic:
		var vehicle := node as DriveableVehicle
		if vehicle != null and not vehicle.autopilot:
			parked = vehicle
			break
	_check(parked != null, "a parked vehicle waits for the player")
	if parked == null:
		return
	game.player.global_position = parked.global_position + Vector3(1.6, 0.6, 0.0)
	await _frames(6)
	InputManager.interact_pressed = true
	await _frames(6)
	if not game.player.is_driving():
		# Something else was closer; enter through the same contract.
		parked.call("interact", game.player)
		await _frames(4)
	_check(game.player.is_driving(), "E puts the player behind the wheel")
	if game.player.is_driving():
		var start: Vector3 = parked.global_position
		parked.throttle_override = 0.8
		await _frames(40)
		_check(parked.global_position.distance_to(start) > 0.5, "the car drives when throttled")
		_check(parked.kmh() > 5, "the speedometer reads a speed")
		parked.throttle_override = 0.0
		InputManager.interact_pressed = true
		await _frames(6)
		_check(not game.player.is_driving(), "E gets the player out again")
	game.player.global_position = ChapterManager.get_spawn_position()
	await _frames(4)


## Phase 10/17: the booth charges for a spray and calls the patrol off. Run
## with the heat raised on purpose, so the result does not depend on how a
## gunfight went.
func _check_spray(game: Node) -> void:
	if game.player.is_driving():
		InputManager.interact_pressed = true
		await _frames(6)
	CombatSystem.add_money(300)
	var before_money: int = CombatSystem.money
	var scene: PackedScene = load("res://scenes/vehicles/vehicle.tscn")
	if scene == null:
		_check(false, "vehicle.tscn loads for the spray booth")
		return
	var car := scene.instantiate()
	game.add_child(car)
	car.global_position = game.garage.global_position + Vector3(7.0, 0.2, 0.0)
	await _frames(6)
	game.player.global_position = car.global_position + Vector3(1.6, 0.6, 0.0)
	await _frames(6)
	car.call("interact", game.player)
	await _frames(6)
	game.pursuit.raise_heat(2)
	await _frames(4)
	car.global_position = game.garage.global_position + Vector3(1.5, 0.3, 0.0)
	await _frames(30)
	_check(int(game.pursuit.wanted_level) == 0, "the garage calls off the patrol")
	_check(CombatSystem.money < before_money, "the garage charges for the spray")
	# Get out again so this car stops carrying the player around.
	InputManager.interact_pressed = true
	await _frames(8)


## Phase 11: the little lot next to the garage sells a faster car.
func _check_car_dealer(game: Node) -> void:
	if game.player.is_driving():
		InputManager.interact_pressed = true
		await _frames(6)
	CombatSystem.add_money(300)
	var before: int = CombatSystem.money
	var cars: int = get_tree().get_nodes_in_group("vehicle").size()
	game.player.global_position = game.dealer.global_position + Vector3(1.4, 0.6, 0.0)
	await _frames(6)
	InputManager.interact_pressed = true
	await _frames(8)
	if CombatSystem.money >= before:
		game.dealer.call("interact", game.player)
		await _frames(4)
	_check(CombatSystem.money < before, "the car lot takes the taka")
	_check(get_tree().get_nodes_in_group("vehicle").size() > cars, "a new car waits in the lot")


## Phase 17b: the yard behind the garage buys hot metal.
func _check_chop_shop(game: Node) -> void:
	var scene: PackedScene = load("res://scenes/vehicles/vehicle.tscn")
	if scene == null:
		_check(false, "vehicle.tscn loads for the yard")
		return
	var car := scene.instantiate()
	car.vehicle_kind = "car"
	car.stolen = true
	game.add_child(car)
	car.global_position = game.chop_shop.global_position + Vector3(0.0, 0.4, 2.0)
	await _frames(4)
	var before: int = CombatSystem.money
	game.chop_shop.call("interact", game.player)
	await _frames(6)
	_check(CombatSystem.money > before, "the yard pays for a hot car")
	_check(not is_instance_valid(car) or bool(car.is_queued_for_deletion()),
		"the car is broken up for parts")


## Phase 17b: the garage fits upgrades once the car is parked in the bay.
func _check_upgrades(game: Node) -> void:
	if game.player.is_driving():
		InputManager.interact_pressed = true
		await _frames(6)
	var scene: PackedScene = load("res://scenes/vehicles/vehicle.tscn")
	if scene == null:
		_check(false, "vehicle.tscn loads for the upgrade bench")
		return
	var car := scene.instantiate()
	game.add_child(car)
	CombatSystem.add_money(200)
	var before: int = CombatSystem.money
	var speed_before: float = car.max_speed
	car.global_position = game.garage.global_position
	game.player.global_position = game.garage.global_position + Vector3(1.2, 0.6, 0.0)
	await _frames(6)
	game.garage.call("interact", game.player)
	await _frames(6)
	_check(CombatSystem.money < before, "an upgrade costs taka")
	_check(car.upgrades.size() > 0 or car.max_speed > speed_before,
		"the car comes out of the bay tuned")
	game.player.global_position = ChapterManager.get_spawn_position()
	await _frames(4)


## Phase 17a: the siren dims the sky and the all-clear brings the lamps back.
func _check_blackout(game: Node) -> void:
	game.blackout.call("start_drill")
	await _frames(4)
	_check(bool(game.blackout.call("is_blackout_active")), "the siren starts a blackout")
	_check(bool(game.time_of_day.get("dimmed")), "the sky goes dark during a blackout")
	game.blackout.call("end_drill")
	await _frames(4)
	_check(not bool(game.time_of_day.get("dimmed")), "the lamps come back after the all-clear")


## Phase 17a: the foot patrol is out and it notices you in the open.
func _check_patrol(game: Node) -> void:
	_check(get_tree().get_nodes_in_group("patrol_squad").size() == 1,
		"a foot patrol walks the perimeter in 1971")
	_check(int(game.patrol.call("member_count")) >= 3, "the patrol has three soldiers")
	game.pursuit.clear()
	var spotted := false
	for i in 40:
		game.player.global_position = game.patrol.global_position + Vector3(2.0, 0.6, 0.0)
		await _frames(1)
		if int(game.pursuit.wanted_level) > 0:
			spotted = true
			break
	_check(spotted, "the foot patrol spots you in the open")
	game.pursuit.clear()
	game.player.global_position = ChapterManager.get_spawn_position()
	await _frames(4)


## Phase 18b: order a car, take it from the impound lot, deliver it.
func _check_theft(game: Node) -> void:
	if game.player.is_driving():
		InputManager.interact_pressed = true
		await _frames(6)
	var before: int = CombatSystem.money
	game.player.global_position = game.car_theft.global_position + Vector3(1.4, 0.6, 0.0)
	await _frames(6)
	game.car_theft.call("interact", game.player)
	await _frames(4)
	_check(str(game.car_theft.call("stage")) == "fetch", "the fence takes a car order")
	var car := get_tree().get_first_node_in_group("theft_car")
	_check(car is DriveableVehicle, "a seized car waits at the impound lot")
	if not car is DriveableVehicle:
		return
	var body := car as DriveableVehicle
	# Walk to the car, never the other way round: a car that arrives next to the
	# fence is already home, and the fence sells it out from under the bot.
	game.player.global_position = body.global_position + Vector3(1.6, 0.6, 0.0)
	await _frames(6)
	body.call("interact", game.player)
	await _frames(6)
	_check(game.player.is_driving(), "the impound car can be taken")
	if game.player.is_driving():
		body.global_position = game.car_theft.global_position + Vector3(1.0, 0.3, 0.0)
		await _frames(10)
	_check(CombatSystem.money > before, "delivering the car pays")
	_check(str(game.car_theft.call("stage")) == "idle", "the order closes once the car is in")
	if game.player.is_driving():
		InputManager.interact_pressed = true
		await _frames(6)
	game.player.global_position = ChapterManager.get_spawn_position()
	await _frames(4)


## Phase 18c: the sergeant fines speed, the court takes a hot car, the mike talks.
func _check_city_police(game: Node) -> void:
	_check(bool(game.city_police.call("is_on_duty")), "the city police are on duty in 2024")
	if game.player.is_driving():
		InputManager.interact_pressed = true
		await _frames(6)
	# The loudspeaker is free: it is a voice, not a fine.
	game.player.global_position = game.city_police.global_position + Vector3(1.2, 0.6, 0.0)
	await _frames(6)
	game.city_police.call("interact", game.player)
	await _frames(4)
	_check(int(game.city_police.call("fines")) == 0, "the loudspeaker is not a fine")
	# Speeding past the sergeant.
	CombatSystem.add_money(200)
	var money: int = CombatSystem.money
	var scene: PackedScene = load("res://scenes/vehicles/vehicle.tscn")
	if scene == null:
		_check(false, "vehicle.tscn loads for the city police")
		return
	var car := scene.instantiate()
	game.add_child(car)
	car.global_position = game.player.global_position + Vector3(4.0, 0.3, 0.0)
	await _frames(4)
	game.player.global_position = car.global_position + Vector3(1.6, 0.6, 0.0)
	await _frames(4)
	car.call("interact", game.player)
	await _frames(4)
	if not game.player.is_driving():
		_check(false, "the player can take a car to the crossing")
		return
	var sergeant: Vector3 = game.city_police.call("sergeant_position")
	for i in 5:
		car.set("speed", 16.0)
		car.global_position = sergeant + Vector3(1.0, 0.3, 0.0)
		await _frames(2)
	_check(CombatSystem.money < money, "the sergeant fines speeding")
	_check(int(game.city_police.call("fines")) >= 1, "the fine is on the record")
	# Hot car at the mobile court.
	game.pursuit.raise_heat(1)
	money = CombatSystem.money
	var court: Vector3 = game.city_police.call("court_position")
	for i in 4:
		car.global_position = court + Vector3(1.0, 0.3, 0.0)
		await _frames(3)
	_check(int(game.pursuit.wanted_level) == 0, "the mobile court clears the heat")
	_check(int(game.city_police.call("fines")) >= 2, "the court writes its own fine")
	_check(not game.player.is_driving(), "the court sends you home on foot")
	game.player.global_position = ChapterManager.get_spawn_position()
	await _frames(4)


## Phase 19b: the archive screen lists every record, found or not.
func _check_archive(game: Node) -> void:
	var ui := game.get_node_or_null("ArchiveUI")
	_check(ui != null, "the archive screen is in the game")
	if ui == null:
		return
	ui.call("open_archive")
	await _frames(4)
	_check(bool(ui.get("visible")), "H opens the archive")
	var entries: Array = ui.call("gallery_entries")
	_check(entries.size() == HistoricalArchive.DOCUMENT_IDS.size(),
		"the gallery shows every record, found or not")
	var locked := 0
	for entry in entries:
		var button := entry as Button
		if button == null:
			continue
		if button.disabled:
			locked += 1
			_check(not button.text.contains("1971") or button.text.contains("—"),
				"a locked record does not give away its title")
	_check(locked >= 1, "an unfinished archive shows what is missing")
	ui.call("close_archive")
	await _frames(4)
	_check(not bool(ui.get("visible")), "the archive closes again")


## Phase 19a: the boat is rowable, stays on the water and lands on the far bank.
func _check_boat(game: Node) -> void:
	if game.player.is_driving():
		InputManager.interact_pressed = true
		await _frames(6)
	var boat: RowBoat = null
	for node in get_tree().get_nodes_in_group("boat_1971"):
		var row := node as RowBoat
		if row != null:
			boat = row
			break
	_check(boat != null, "the camp boat is a vehicle you can row")
	if boat == null:
		return
	game.player.global_position = boat.global_position + Vector3(1.6, 0.6, 0.0)
	await _frames(8)
	boat.call("interact", game.player)
	await _frames(8)
	_check(game.player.is_driving(), "E puts the player in the boat")
	_check(bool(boat.call("is_rowing")), "the boat knows someone is at the oars")
	var start_z: float = boat.global_position.z
	boat.throttle_override = 1.0
	await _frames(45)
	_check(boat.global_position.z < start_z - 0.5, "the boat rows up the river")
	_check(boat.global_position.z >= -39.6, "the hull does not row out of the water")
	# Row the rest of the crossing.
	for i in 4:
		boat.throttle_override = 1.0
		await _frames(45)
	boat.throttle_override = 0.0
	await _frames(6)
	_check(str(boat.call("bank")) == "far", "the boat reaches the far bank")
	boat.call("exit")
	await _frames(10)
	_check(not game.player.is_driving(), "the player steps out of the boat")
	_check(game.player.global_position.y > 0.3, "the player steps out onto dry land")
	# Leave the boat at the dock: the chapter's last cutscene is played there.
	boat.global_position = Vector3(0.0, 0.16, -26.2)
	boat.rotation.y = PI
	game.player.global_position = ChapterManager.get_spawn_position()
	await _frames(4)


## Phase 22: the sky turns, the fog follows and the light comes down with it.
func _check_weather(game: Node) -> void:
	var env: Environment = game.world_environment.environment
	game.weather.call("set_weather", "clear")
	await _frames(4)
	var clear_fog: float = env.fog_density
	_check(absf(float(game.time_of_day.weather_scale) - 1.0) < 0.01, "a clear sky is full light")
	game.weather.call("set_weather", "storm")
	await _frames(6)
	_check(bool(game.weather.call("is_storm")), "the storm lands")
	_check(bool(game.weather.call("is_raining")), "the storm rains")
	_check(env.fog_density > clear_fog, "a storm thickens the fog")
	_check(float(game.time_of_day.weather_scale) < 0.7, "a storm takes the light down")
	var rain: CPUParticles3D = game.weather.call("rain_node")
	_check(rain != null, "there is rain in the sky")
	if rain != null:
		_check(rain.emitting, "the rain is falling")
	game.weather.call("set_weather", "clear")
	await _frames(6)
	_check(not bool(game.weather.call("is_raining")), "the sky can clear again")
	_check(rain != null and not rain.emitting, "the rain stops")


## Phase 22: the phone opens, changes screens, tunes and closes.
func _check_phone(game: Node) -> void:
	_check(not bool(game.phone.call("is_open")), "the phone is in the pocket")
	game.phone.call("open")
	await _frames(4)
	_check(bool(game.phone.call("is_open")), "Tab opens the phone")
	_check(game.player.input_locked, "the player stops walking while the phone is up")
	game.phone.call("next_tab")
	_check(str(game.phone.call("tab_name")) == "radio", "the phone changes screens")
	var tuned := str(game.phone.call("use_current_tab"))
	_check(tuned != "", "the radio screen tunes a station")
	game.phone.call("select_tab", 2)
	_check(str(game.phone.call("tab_name")) == "gallery", "the gallery screen opens")
	game.phone.call("select_tab", 3)
	await _frames(2)
	var body := str(game.phone.body_label.text)
	_check(body != "", "the info screen has something to say")
	game.phone.call("close")
	await _frames(4)
	_check(not bool(game.phone.call("is_open")), "Tab closes the phone")
	_check(not game.player.input_locked, "the player can walk again")


## Phase 22: right mouse raises the sights on a gun and the camera comes in.
func _check_sights(game: Node) -> void:
	var combat: PlayerCombat = game.player.combat
	var camera: Node3D = get_tree().get_first_node_in_group("camera")
	_check(camera != null, "the camera is there to aim through")
	combat.call("equip", "pistol", 12)
	await _frames(4)
	_check(bool(combat.call("is_armed")), "a pistol is in hand")
	InputManager.block_held = true
	await _frames(30)
	_check(bool(combat.call("is_aiming")), "right mouse raises the sights")
	if camera != null:
		var lens := camera.get_node("SpringArm3D/Camera3D") as Camera3D
		_check(lens != null and lens.fov < 68.0, "aiming narrows the lens")
	InputManager.block_held = false
	await _frames(30)
	_check(not bool(combat.call("is_aiming")), "the sights come down")
	combat.call("switch_to_fists")
	await _frames(2)


## Phase 22: heat you cannot see behind you becomes a search, then a cold trail.
func _check_search(game: Node) -> void:
	game.pursuit.call("clear")
	await _frames(4)
	_check(str(game.pursuit.call("search_state")) == "clear", "no heat, no police")
	game.pursuit.call("raise_heat", 2)
	# Freeze new spawns for this check: a unit that lands next to the player
	# would count as eyes and there would be no cold trail to test.
	game.pursuit.set("_spawn_timer", 9999.0)
	await _frames(100)
	_check(str(game.pursuit.call("search_state")) == "pursuing", "heat brings eyes")
	# Step well outside sight and wait out the trail.
	game.player.global_position = Vector3(220.0, 0.6, 220.0)
	await _frames(420)
	_check(str(game.pursuit.call("search_state")) == "searching", "a cold trail becomes a search")
	game.pursuit.call("clear")
	await _frames(4)
	_check(str(game.pursuit.call("search_state")) == "clear", "clearing the heat ends the search")
	game.player.global_position = ChapterManager.get_spawn_position()
	await _frames(4)


## Phase 22: birds in the day, none in the rain.
func _check_ambient_life(game: Node) -> void:
	_check(int(game.ambient_life.call("bird_count")) >= 8, "there are birds over the city")
	game.weather.call("set_weather", "storm")
	await _frames(6)
	var hidden := true
	for node in get_tree().get_nodes_in_group("bird"):
		if (node as Node3D).visible:
			hidden = false
			break
	_check(hidden, "birds stay down in a storm")
	game.weather.call("set_weather", "clear")
	await _frames(6)
	var shown := false
	for node in get_tree().get_nodes_in_group("bird"):
		if (node as Node3D).visible:
			shown = true
			break
	_check(shown, "the birds come back with the sun")


## Phase 23: switching protagonist changes what is in their hands and on the dial.
func _check_characters(game: Node) -> void:
	var original := CharacterSystem.current_character_id
	CharacterSystem.apply_character("fighter_01")
	await _frames(6)
	var combat: PlayerCombat = game.player.combat
	_check(str(combat.weapon_kind) == "rifle", "the fighter carries a rifle")
	_check(int(combat.ammo) > 0, "and it is loaded")
	var fighter_station := int((CharacterSystem.PROFILES["fighter_01"] as Dictionary).get("station", 0))
	var expected := mini(fighter_station, int(game.radio.call("station_count")) - 1)
	_check(int(game.radio.call("current_index")) == expected,
		"the fighter's radio opens on his station")
	CharacterSystem.apply_character(original)
	await _frames(6)
	var profile := CharacterSystem.profile_for(original)
	var expected_weapon := str(profile.get("weapon", ""))
	if expected_weapon == "":
		expected_weapon = "fists"
	_check(str(combat.weapon_kind) == expected_weapon, "the original kit comes back")


## Phase 23: a wall in front of the player soaks most of a hit.
func _check_cover(game: Node) -> void:
	if game.player.is_driving():
		InputManager.interact_pressed = true
		await _frames(6)
	game.player.global_position = ChapterManager.get_spawn_position()
	await _frames(4)
	# A test wall, one metre in front of the player.
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.0, 3.0, 0.4)
	shape.shape = box
	wall.add_child(shape)
	game.add_child(wall)
	wall.global_position = game.player.global_position + Vector3(0.0, 1.5, 1.2)
	await _frames(4)
	_check(bool(game.cover.call("try_take_cover")), "C finds the wall")
	_check(bool(game.cover.call("is_in_cover")), "the player is in cover")
	var before := CombatSystem.health
	CombatSystem.damage_player(20.0)
	await _frames(2)
	var taken: float = before - CombatSystem.health
	_check(taken > 0.0 and taken < 20.0, "cover soaks most of the hit")
	game.cover.call("expose")
	_check(absf(float(game.cover.call("damage_multiplier")) - 1.0) < 0.01,
		"stepping out puts you back in the open")
	game.cover.call("leave_cover")
	_check(not bool(game.cover.call("is_in_cover")), "C leaves cover")
	wall.queue_free()
	CombatSystem.heal_player(100.0)
	await _frames(2)


## Phase 23: bike, CNG and truck are parked and drive differently.
func _check_showroom(game: Node) -> void:
	_check(int(game.showroom.call("vehicle_count")) >= 3, "three machines on the pads")
	var bike: DriveableVehicle = game.showroom.call("vehicle_of_kind", "bike")
	var truck: DriveableVehicle = game.showroom.call("vehicle_of_kind", "truck")
	var cng: DriveableVehicle = game.showroom.call("vehicle_of_kind", "cng")
	_check(bike != null and truck != null and cng != null, "the bike, the CNG and the truck exist")
	if bike == null or truck == null:
		return
	_check(bike.max_speed > truck.max_speed, "the bike is faster than the truck")
	_check(truck.max_health > bike.max_health, "the truck is tougher than the bike")
	# Drive the CNG a couple of metres.
	game.player.global_position = cng.global_position + Vector3(1.2, 0.6, 0.0)
	await _frames(6)
	cng.call("interact", game.player)
	await _frames(6)
	_check(game.player.is_driving(), "the CNG can be driven")
	cng.throttle_override = 1.0
	await _frames(60)
	cng.throttle_override = 0.0
	_check(absf(cng.speed) > 0.2, "the CNG moves")
	cng.call("exit")
	await _frames(6)
	if game.player.is_driving():
		InputManager.interact_pressed = true
		await _frames(6)
	game.player.global_position = ChapterManager.get_spawn_position()
	await _frames(4)


## Phase 23: rain takes grip and the ground turns wet.
func _check_wet_roads(game: Node) -> void:
	game.weather.call("set_weather", "clear")
	await _frames(6)
	_check(absf(float(game.weather.call("grip_factor")) - 1.0) < 0.01, "a dry road has grip")
	var material: StandardMaterial3D = game.world.ground_material
	_check(material != null, "there is a ground plane to wet")
	if material != null:
		_check(material.roughness > 0.8, "a dry road is rough")
	game.weather.call("set_weather", "storm")
	await _frames(8)
	_check(float(game.weather.call("grip_factor")) < 0.7, "a storm takes the grip away")
	if material != null:
		_check(material.roughness < 0.5, "a wet road shines")
	game.weather.call("set_weather", "clear")
	await _frames(8)
	if material != null:
		_check(material.roughness > 0.8, "the road dries again")


## Phase 21a: the ferry loads, rows and draws a launch when it is hot.
func _check_ferry(game: Node) -> void:
	if game.player.is_driving():
		InputManager.interact_pressed = true
		await _frames(6)
	var ferry: FerryBoat = null
	for node in get_tree().get_nodes_in_group("ferry"):
		var found := node as FerryBoat
		if found != null:
			ferry = found
			break
	_check(ferry != null, "the landing has a ferry")
	if ferry == null:
		return
	_check(int(ferry.call("cargo_count")) == 0, "the ferry is empty before it is loaded")
	game.player.global_position = ferry.global_position + Vector3(1.8, 0.6, 0.0)
	await _frames(8)
	ferry.call("interact", game.player)
	await _frames(8)
	_check(game.player.is_driving(), "E puts the player on the ferry")
	_check(bool(ferry.call("load_cargo", "medicine")), "a crate goes aboard")
	_check(int(ferry.call("cargo_count")) >= 1, "the ferry carries cargo")
	var start: Vector3 = ferry.global_position
	ferry.throttle_override = 1.0
	await _frames(70)
	_check(ferry.global_position.distance_to(start) > 0.5, "a loaded ferry still rows")
	# A hot boat on the water draws a launch.
	game.pursuit.raise_heat(1)
	await _frames(40)
	_check(int(game.pursuit.water_patrol_count()) >= 1, "heat on the water draws a patrol boat")
	game.pursuit.clear()
	await _frames(12)
	_check(int(game.pursuit.water_patrol_count()) == 0, "clearing the heat sends the launch away")
	ferry.throttle_override = 0.0
	ferry.call("exit")
	await _frames(8)
	if game.player.is_driving():
		InputManager.interact_pressed = true
		await _frames(6)
	game.player.global_position = ChapterManager.get_spawn_position()
	await _frames(4)


## Phase 21b: a car bought at the lot is kept and parked on the apron.
func _check_owned_cars(game: Node) -> void:
	if game.player.is_driving():
		InputManager.interact_pressed = true
		await _frames(6)
	var before: int = int(game.owned_garage.call("parked_count"))
	var owned_before: int = SaveSystem.owned_vehicles().size()
	CombatSystem.add_money(300)
	game.player.global_position = game.dealer.global_position + Vector3(1.4, 0.6, 0.0)
	await _frames(8)
	game.dealer.call("interact", game.player)
	await _frames(8)
	_check(SaveSystem.owned_vehicles().size() > owned_before, "a bought car goes into the save")
	game.owned_garage.call("respawn")
	await _frames(8)
	_check(int(game.owned_garage.call("parked_count")) > before,
		"the owned car is standing on the apron")
	_check(get_tree().get_nodes_in_group("owned_car").size() >= 1,
		"owned cars are on the map")
	var owned: DriveableVehicle = null
	for node in get_tree().get_nodes_in_group("owned_car"):
		owned = node as DriveableVehicle
		if owned != null:
			break
	if owned != null:
		var price := int(OwnedGarage.repair_price(owned))
		_check(price >= 0, "a repair has a price")
		owned.take_damage(40.0)
		_check(int(OwnedGarage.repair_price(owned)) > price,
			"a damaged owned car costs more to fix")
	game.player.global_position = ChapterManager.get_spawn_position()
	await _frames(4)


## Phase 21c: the dial turns while driving and takes the score with it.
func _check_radio(game: Node) -> void:
	game.radio.call("set_chapter", ChapterManager.current_chapter_id)
	_check(int(game.radio.call("station_count")) >= 1, "this chapter has a station")
	var first := str((game.radio.call("current_station") as Dictionary).get("name", ""))
	var name := str(game.radio.call("tune_next"))
	_check(name != "", "the dial turns")
	_check(bool(game.radio.call("override_active")), "the tuned station outranks the score")
	var path := AudioManager.current_music_path()
	_check(path.contains("/music/"), "the radio puts a track on")
	if int(game.radio.call("station_count")) > 1:
		_check(name != first, "the next station is a different one")
	# Heat must not steal the dial back while the override is running.
	game.pursuit.raise_heat(2)
	await _frames(20)
	_check(AudioManager.current_music_path() == path, "the dial holds while it is hot")
	game.pursuit.clear()
	await _frames(4)


## Phase 21d: photo mode clears the screen, then puts it back.
func _check_photo_mode(game: Node) -> void:
	_check(not bool(game.photo_mode.call("is_active")), "photo mode is off by default")
	game.photo_mode.call("open")
	await _frames(4)
	_check(bool(game.photo_mode.call("is_active")), "F2 opens photo mode")
	var hud_control := game.hud.get_node_or_null("Control") as CanvasItem
	_check(hud_control != null and not hud_control.visible, "the interface gets out of the way")
	var camera: Node = get_tree().get_first_node_in_group("camera")
	_check(camera != null and bool(camera.get("photo_mode")), "the camera knows it is framing")
	game.photo_mode.call("capture")
	_check(int(game.photo_mode.call("photo_count")) >= 0, "the shutter does not crash headless")
	game.photo_mode.call("close")
	await _frames(4)
	_check(not bool(game.photo_mode.call("is_active")), "F2 closes photo mode")
	_check(hud_control != null and hud_control.visible, "the interface comes back")


## Phase 20: the far bank is a place — beacon, landing and a note.
func _check_far_bank(game: Node) -> void:
	if game.player.is_driving():
		InputManager.interact_pressed = true
		await _frames(6)
	var fire := get_tree().get_first_node_in_group("signal_fire") as SignalFire
	_check(fire != null, "the far bank has a signal fire")
	if fire == null:
		return
	_check(not bool(fire.call("is_lit")), "the beacon is cold before anyone lights it")
	game.player.global_position = fire.global_position + Vector3(1.6, 0.6, 0.0)
	await _frames(8)
	fire.call("interact", game.player)
	await _frames(8)
	_check(bool(fire.call("is_lit")), "the beacon lights when the player reaches it")
	# The landing across the bank: a point with an archive record behind it.
	var found := false
	for node in get_tree().get_nodes_in_group("interactable"):
		var point := node as InfoPoint
		if point != null and str(point.target_id) == "ferry_run":
			found = true
			_check(str(point.document_id) == "document_1971_ferry",
				"the landing carries the ferry manifest")
	_check(found, "the far bank has a ferry landing")
	# The bank is solid ground, not a drop into nothing.
	var bank_point := Vector3(-1.4, 0.5, -40.6)
	game.player.global_position = bank_point + Vector3(0.0, 0.6, 0.0)
	await _frames(20)
	_check(game.player.global_position.y > 0.1, "the far bank holds the player up")
	game.player.global_position = ChapterManager.get_spawn_position()
	await _frames(4)


## Phase 19d: four stars block the road, five keep the beam on you.
func _check_heat_five(game: Node) -> void:
	game.pursuit.clear()
	await _frames(4)
	game.pursuit.raise_heat(4)
	await _frames(24)
	_check(int(game.pursuit.wanted_level) == 4, "the wanted level climbs to four")
	_check(int(game.pursuit.roadblock_count()) >= 1, "four stars put a roadblock in the road")
	game.pursuit.raise_heat(1)
	await _frames(24)
	_check(int(game.pursuit.wanted_level) == 5, "the wanted level reaches five")
	_check(get_tree().get_nodes_in_group("helicopter").size() >= 1,
		"five stars keep the searchlight up")
	game.pursuit.clear()
	await _frames(12)
	_check(int(game.pursuit.roadblock_count()) == 0, "clearing the heat clears the roadblock")
	_check(get_tree().get_nodes_in_group("helicopter").is_empty(),
		"clearing the heat sends the helicopter home")
	game.player.global_position = ChapterManager.get_spawn_position()
	await _frames(4)


## Phase 19c: red light, bus fare, and a paper-pass at the barrier.
func _check_city_extras(game: Node) -> void:
	if game.player.is_driving():
		InputManager.interact_pressed = true
		await _frames(6)
	# The crossing light: roll over the line on red and it costs.
	CombatSystem.add_money(200)
	var money: int = CombatSystem.money
	game.traffic_signal.call("force_phase", "red")
	var scene: PackedScene = load("res://scenes/vehicles/vehicle.tscn")
	if scene == null:
		_check(false, "vehicle.tscn loads for the crossing light")
		return
	var car := scene.instantiate()
	game.add_child(car)
	car.global_position = game.traffic_signal.global_position + Vector3(0.0, 0.3, 6.0)
	await _frames(6)
	game.player.global_position = car.global_position + Vector3(1.6, 0.6, 0.0)
	await _frames(6)
	car.call("interact", game.player)
	await _frames(6)
	if not game.player.is_driving():
		_check(false, "the player can take a car to the crossing")
		return
	for i in 4:
		car.set("speed", 8.0)
		car.global_position = game.traffic_signal.global_position + Vector3(0.0, 0.3, 2.0)
		await _frames(3)
	_check(CombatSystem.money < money, "crossing on red costs taka")
	InputManager.interact_pressed = true
	await _frames(8)
	# The bus: pay the conductor, wait, step down at the far end.
	if game.player.is_driving():
		car.call("exit")
		await _frames(6)
	game.player.global_position = game.bus_stop.global_position + Vector3(1.4, 0.6, 0.0)
	await _frames(6)
	var before_bus := CombatSystem.money
	var from: Vector3 = game.player.global_position
	game.bus_stop.call("interact", game.player)
	await _frames(4)
	_check(CombatSystem.money < before_bus, "the conductor takes the fare")
	_check(bool(game.bus_stop.call("is_riding")), "the bus is on its way")
	await get_tree().create_timer(1.8).timeout
	_check(game.player.global_position.distance_to(from) > 10.0,
		"the bus puts the player down at the other shelter")
	# The barrier: papers are good for a clean record.
	game.pursuit.clear()
	game.player.global_position = game.checkpost.global_position + Vector3(2.0, 0.6, 0.0)
	await _frames(8)
	game.checkpost.call("interact", game.player)
	await _frames(4)
	_check(float(game.checkpost.call("paper_grace")) > 0.0,
		"showing papers lifts the barrier")
	game.player.global_position = ChapterManager.get_spawn_position()
	await _frames(4)


## Phase 17c: a metro ticket carries you across the road.
func _check_metro(game: Node) -> void:
	if game.player.is_driving():
		InputManager.interact_pressed = true
		await _frames(6)
	CombatSystem.add_money(60)
	var before: int = CombatSystem.money
	var start: Vector3 = game.player.global_position
	game.player.global_position = game.metro_station.global_position + Vector3(1.2, 0.6, 1.2)
	await _frames(6)
	game.metro_station.call("interact", game.player)
	await _frames(4)
	_check(CombatSystem.money < before, "the metro takes the fare")
	_check(game.player.global_position.distance_to(start) > 5.0,
		"the train puts you down elsewhere")


## Phase 17c: the rickshaw is a fare, not a friend.
func _check_rickshaw(game: Node) -> void:
	CombatSystem.add_money(60)
	var before: int = CombatSystem.money
	game.player.global_position = game.rickshaw_ride.global_position + Vector3(1.2, 0.6, 0.0)
	await _frames(6)
	game.rickshaw_ride.call("interact", game.player)
	await _frames(4)
	_check(CombatSystem.money < before, "the rickshaw takes the fare")
	_check(game.player.global_position.distance_to(RickshawRide.DESTINATION) < 2.0,
		"the rickshaw drops you by the market")


## Phase 17c: the courier desk pays when the parcel arrives.
func _check_delivery(game: Node) -> void:
	var before: int = CombatSystem.money
	game.player.global_position = game.delivery_job.global_position + Vector3(1.4, 0.6, 0.0)
	await _frames(6)
	game.delivery_job.call("interact", game.player)
	await _frames(4)
	var target := get_tree().get_first_node_in_group("delivery_target")
	_check(target != null, "the courier desk hands out a parcel")
	if target != null:
		game.player.global_position = (target as Node3D).global_position + Vector3(0.0, 0.6, 0.0)
		await _frames(12)
		_check(CombatSystem.money > before, "the parcel pays on delivery")


## Phase 16a: take a chore at the camp board and get paid on arrival.
func _check_job_board(game: Node) -> void:
	CombatSystem.add_money(50)
	var before: int = CombatSystem.money
	game.player.global_position = game.job_board.global_position + Vector3(1.4, 0.6, 0.0)
	await _frames(6)
	InputManager.interact_pressed = true
	await _frames(8)
	var target := get_tree().get_first_node_in_group("job_target")
	if target == null:
		game.job_board.call("interact", game.player)
		await _frames(4)
		target = get_tree().get_first_node_in_group("job_target")
	_check(target != null, "the board hands out a chore")
	if target != null:
		game.player.global_position = (target as Node3D).global_position + Vector3(0.0, 0.6, 0.0)
		await _frames(12)
		_check(CombatSystem.money > before, "the chore pays out")


## Phase 12: tea heals for taka.
func _check_tea(game: Node) -> void:
	CombatSystem.add_money(80)
	CombatSystem.damage_player(25.0)
	await _frames(2)
	var health_before: float = CombatSystem.health
	var money_before: int = CombatSystem.money
	game.player.global_position = game.tea_stall.global_position + Vector3(1.4, 0.6, 0.0)
	await _frames(6)
	InputManager.interact_pressed = true
	await _frames(8)
	if CombatSystem.health <= health_before:
		game.tea_stall.call("interact", game.player)
		await _frames(4)
	_check(CombatSystem.health > health_before, "tea heals the player")
	_check(CombatSystem.money < money_before, "tea costs taka")


## Phase 12: resting at the safehouse heals, clears the heat and saves.
func _check_rest(game: Node) -> void:
	CombatSystem.damage_player(30.0)
	game.pursuit.raise_heat(2)
	await _frames(6)
	game.player.global_position = game.safehouse.global_position + Vector3(1.2, 0.6, 0.0)
	await _frames(6)
	InputManager.interact_pressed = true
	await _frames(8)
	if int(game.pursuit.wanted_level) > 0:
		game.safehouse.call("interact", game.player)
		await _frames(4)
	_check(CombatSystem.health >= CombatSystem.get_max_health() - 0.5, "resting heals the player")
	_check(int(game.pursuit.wanted_level) == 0, "resting calls off the patrol")
	_check(SaveSystem.has_save_file(), "resting writes a save")


## Phase 8: dropped firearms are picked up, fire and spend ammo.
func _check_weapon_pickup(game: Node) -> void:
	var scene: PackedScene = load("res://scenes/combat/weapon_pickup.tscn")
	if scene == null:
		_check(false, "weapon_pickup.tscn loads for the bot")
		return
	var pickup := scene.instantiate()
	game.add_child(pickup)
	if pickup is Node3D:
		(pickup as Node3D).global_position = game.player.global_position + Vector3(1.0, 0.0, 0.0)
	await _frames(4)
	_check(str(pickup.call("get_prompt")) != "", "a dropped weapon shows a prompt")
	InputManager.interact_pressed = true
	await _frames(5)
	var combat = game.player.combat
	if combat.weapon_kind != "pistol":
		if is_instance_valid(pickup):
			pickup.call("interact", game.player)
		await _frames(3)
	var steps := 0
	while DialogueSystem.is_active and steps < 12:
		steps += 1
		DialogueSystem.advance()
		await _frames(2)
	_check(combat.weapon_kind == "pistol", "picking the pistol up arms the player")
	_check(combat.ammo > 0, "the pickup carries rounds")
	# Let the melee/dialogue cooldown expire so the shot is allowed.
	await get_tree().create_timer(0.4).timeout
	var before: int = combat.ammo
	combat.attack()
	await _frames(2)
	_check(combat.ammo == before - 1, "firing spends one round")


## Phase 11: 1971 sends a searchlight helicopter at two stars.
func _check_helicopter(game: Node) -> void:
	game.pursuit.clear()
	await _frames(2)
	game.pursuit.raise_heat(2)
	await _frames(8)
	_check(get_tree().get_nodes_in_group("helicopter").size() >= 1,
		"the searchlight helicopter takes off at two stars")
	game.pursuit.clear()
	await _frames(6)
	_check(get_tree().get_nodes_in_group("helicopter").is_empty(),
		"the helicopter is recalled when the heat ends")


## Phase 9: fire from the driver's seat, watch the wanted level rise and
## then clear it again so the chase cannot disturb the missions.
func _check_drive_by(game: Node) -> void:
	var parked: DriveableVehicle = null
	for node in get_tree().get_nodes_in_group("vehicle"):
		var vehicle := node as DriveableVehicle
		if vehicle != null and not vehicle.autopilot and not vehicle.is_wrecked:
			parked = vehicle
			break
	_check(parked != null, "a car is free for the drive-by test")
	if parked == null:
		return
	var combat = game.player.combat
	if combat.weapon_kind == "fists":
		combat.equip("pistol", 20)
	game.player.global_position = parked.global_position + Vector3(1.6, 0.6, 0.0)
	await _frames(4)
	parked.call("interact", game.player)
	await _frames(4)
	_check(game.player.is_driving(), "the armed player can get into the car")
	if not game.player.is_driving():
		return
	await get_tree().create_timer(0.5).timeout
	var before: int = combat.ammo
	InputManager.attack_pressed = true
	await _frames(4)
	_check(combat.ammo == before - 1, "clicking from the driver's seat fires the gun")
	_check(game.pursuit.wanted_level > 0, "gunfire raises the wanted level")
	# The patrol only shows up after a short delay; give slow CI room.
	var chase_wait := 0.0
	while int(game.pursuit.chaser_count()) < 1 and chase_wait < 9.0:
		await get_tree().create_timer(0.5).timeout
		chase_wait += 0.5
	_check(int(game.pursuit.chaser_count()) >= 1, "a patrol car joins the chase")
	# The spray booth is checked on its own, in _check_spray, so a chase that
	# wrecks the car we are sitting in cannot decide the result here.
	var car: Node3D = game.player.current_vehicle()
	# Phase 12: stop at the stand, let the fare climb in, drive to the beam.
	var fare_before: int = CombatSystem.money
	if car != null:
		for i in 6:
			car.global_position = game.fare_stand.global_position + Vector3(1.8, 0.35, 0.0)
			if car.get("throttle_override") != null:
				car.set("throttle_override", 0.0)
			if car.get("speed") != null:
				car.set("speed", 0.0)
			await _frames(40)
	var drop := get_tree().get_first_node_in_group("fare_drop")
	_check(drop != null, "stopping at the stand picks up a fare")
	if drop != null and car != null:
		car.global_position = (drop as Node3D).global_position + Vector3(0.0, 0.35, 0.0)
		await _frames(16)
		_check(CombatSystem.money > fare_before, "the fare pays out in taka")
	# Phase 15: the checkpost lifts for a clean car, radios in a wanted one.
	game.pursuit.clear()
	CombatSystem.heal_player(9999.0)
	await _frames(4)
	if car != null:
		for i in 4:
			car.global_position = game.checkpost.global_position + Vector3(2.0, 0.35, 0.0)
			if car.get("throttle_override") != null:
				car.set("throttle_override", 0.0)
			if car.get("speed") != null:
				car.set("speed", 0.0)
			await _frames(35)
	_check(game.checkpost.is_barrier_open(), "the barrier lifts for a car with no heat")
	CombatSystem.heal_player(9999.0)
	if car != null:
		for i in 4:
			# Hold the heat while the constable looks, so the radio call is not
			# racing the cooling clock.
			game.pursuit.raise_heat(1)
			car.global_position = game.checkpost.global_position + Vector3(2.0, 0.35, 0.0)
			if car.get("throttle_override") != null:
				car.set("throttle_override", 0.0)
			if car.get("speed") != null:
				car.set("speed", 0.0)
			await _frames(40)
	_check(int(game.pursuit.wanted_level) >= 2, "the checkpost radios in a wanted car")
	game.pursuit.clear()
	await _frames(4)
	InputManager.interact_pressed = true
	await _frames(6)
	game.pursuit.clear()
	await _frames(3)
	_check(int(game.pursuit.wanted_level) == 0, "the wanted level can be cleared again")
	await _check_car_dealer(game)
	await _check_tea(game)
	await _check_rest(game)
	combat.switch_to_fists()
	await _frames(2)
	_check(combat.weapon_kind == "fists", "the player can go back to fists")
	game.player.global_position = ChapterManager.get_spawn_position()
	await _frames(4)


## Phase 7: walk up to every hostile and punch until the stage is cleared.
## Heals between swings so a bad exchange cannot end the run — this bot
## tests mission logic, not player skill.
func _fight(game: Node) -> void:
	var waited := 0.0
	var empty_checks := 0
	while waited < 30.0:
		if CombatSystem.is_dead:
			await get_tree().create_timer(2.5).timeout
			waited += 2.5
			continue
		var enemies := _alive_enemies()
		if enemies.is_empty():
			empty_checks += 1
			if empty_checks > 10:
				return
			await _frames(2)
			waited += 0.05
			continue
		empty_checks = 0
		var target: Node3D = enemies[0] as Node3D
		game.player.global_position = target.global_position + Vector3(1.4, 0.0, 0.0)
		var dir: Vector3 = target.global_position - game.player.global_position
		game.player.get_node("Model").rotation.y = atan2(dir.x, dir.z)
		CombatSystem.heal_player(999.0)
		game.player.attack()
		await _frames(4)
		waited += 0.07
	_check(_alive_enemies().is_empty(), "every enemy of the encounter is down")


## Phase 7: stand still and survive the wave until the timer ends.
func _hold_out(duration: float) -> void:
	var waited := 0.0
	while waited < duration + 6.0:
		var stage := MissionSystem.get_active_stage()
		if stage.is_empty() or str(stage.get("type", "")) != "survive":
			return
		CombatSystem.heal_player(999.0)
		await get_tree().create_timer(0.5).timeout
		waited += 0.5
	_check(waited < duration + 6.0, "the survive stage finished in time")


## Phase 11: stay alive until the scripted chase is over (or slip it).
func _evade(duration: float) -> void:
	var waited := 0.0
	while waited < duration + 8.0:
		var stage := MissionSystem.get_active_stage()
		if stage.is_empty() or str(stage.get("type", "")) != "escape":
			return
		CombatSystem.heal_player(999.0)
		await get_tree().create_timer(0.5).timeout
		waited += 0.5
	_check(waited < duration + 8.0, "the escape stage finished in time")


func _alive_enemies() -> Array:
	var list: Array = []
	for node in get_tree().get_nodes_in_group("enemy"):
		var enemy := node as EnemyFighter
		if enemy != null and not enemy.is_dead:
			list.append(enemy)
	return list


func _npc_for_effect(effect: String) -> NPC:
	for node in get_tree().get_nodes_in_group("interactable"):
		if node is NPC and node.dialogue_id != "":
			var path := "res://data/dialogues/%s.json" % node.dialogue_id
			var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			if typeof(data) == TYPE_DICTIONARY and str(data.get("effect", "")) == effect:
				return node
	return null


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
		await get_tree().process_frame


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		printerr("FAIL: " + label)


## Phase 24: the tea stall and the shop-house open into real rooms.
func _check_interiors(game: Node) -> void:
	var doors: Array = get_tree().get_nodes_in_group("building_door")
	_check(doors.size() >= 2, "the street has doors")
	var street_doors: Array = []
	for node in doors:
		if str(node.get("interior_kind")) != "exit":
			street_doors.append(node)
	_check(street_doors.size() >= 2, "two street doors wait for the player")
	_check(not bool(game.interiors.call("is_inside")), "the player starts outside")
	var kinds: Array = []
	for node in street_doors:
		kinds.append(str(node.get("interior_kind")))
	_check(kinds.has("teahouse"), "the tea stall can be entered")
	_check(kinds.has("shop"), "the shop-house can be entered")
	if street_doors.is_empty():
		return
	var door: Node3D = street_doors[0] as Node3D
	game.player.global_position = door.global_position + door.call("_facing_offset")
	await _frames(6)
	InputManager.interact_pressed = true
	await _frames(8)
	if not bool(game.interiors.call("is_inside")):
		door.call("interact", game.player)
		await _frames(4)
	_check(bool(game.interiors.call("is_inside")), "E walks the player inside")
	_check(str(game.interiors.call("current_kind")) == str(door.get("interior_kind")),
		"the room matches the door")
	_check(int(game.interiors.call("room_count")) >= 1, "the room was built")
	var inside: Vector3 = game.player.global_position
	_check(inside.y > 0.0 and inside.y < 3.0, "the player stands on the room floor")
	_check(inside.distance_to(door.global_position) > 5.0, "the player is no longer on the street")
	# The exit door inside the room takes the player back out. The rooms are
	# built lazily, so the group has to be asked again once we are inside.
	var exits: Array = []
	for node in get_tree().get_nodes_in_group("building_door"):
		if str(node.get("interior_kind")) == "exit":
			exits.append(node)
	_check(exits.size() >= 1, "there is a way out")
	_check(get_tree().get_nodes_in_group("building_door").size() > doors.size(),
		"the room has a door of its own")
	if not exits.is_empty():
		var exit_door: Node3D = exits[0] as Node3D
		game.player.global_position = exit_door.global_position + Vector3(0.0, 0.0, 1.0)
		await _frames(4)
		InputManager.interact_pressed = true
		await _frames(8)
		if bool(game.interiors.call("is_inside")):
			exit_door.call("interact", game.player)
			await _frames(4)
	_check(not bool(game.interiors.call("is_inside")), "the exit door puts the player back out")
	await _frames(4)
	_check(game.player.global_position.distance_to(door.global_position) < 4.0,
		"the player is back by the door on the pavement")
	game.player.global_position = ChapterManager.get_spawn_position()
	await _frames(4)


## Phase 24: traffic waits at a red light and honks at the player.
func _check_traffic_rules(game: Node) -> void:
	if game.traffic_signal == null:
		return
	game.traffic_signal.call("force_phase", "red")
	await _frames(4)
	_check(bool(game.traffic_signal.call("is_red")), "the junction is red")
	var cars: Array = []
	for node in game.traffic.get_children():
		var car := node as DriveableVehicle
		if car != null and car.autopilot:
			cars.append(car)
	_check(cars.size() >= 1, "traffic cars are on autopilot")
	if cars.is_empty():
		return
	var car: DriveableVehicle = cars[0]
	car.set("_honk_cooldown", 0.0)
	car.global_position = game.traffic_signal.global_position + Vector3(0.0, 0.3, -3.0)
	car.set("speed", 6.0)
	await _frames(30)
	_check(absf(car.speed) < 3.0, "the car has stopped for the red light")
	# The impatient honk: park the player in the way.
	var horn_before: int = car.call("honk_count")
	game.player.global_position = car.global_position + Vector3(1.5, 0.4, 0.0)
	await _frames(40)
	_check(int(car.call("honk_count")) > horn_before, "the driver honks at the player")
	# Step out of the road, or the driver would keep braking for us. The rest
	# of the traffic (police cars included) steps aside too: this check is about
	# the light, and since Phase 26 a car queues behind anything stopped in its
	# lane.
	var moved: Array = _park_everyone_but([car])
	game.player.global_position = car.global_position + Vector3(9.0, 0.4, 0.0)
	await _frames(4)
	game.traffic_signal.call("force_phase", "green")
	await _frames(4)
	_check(not bool(game.traffic_signal.call("is_red")), "the junction clears")
	await _frames(10)
	var neighbours := ""
	for node in get_tree().get_nodes_in_group("vehicle"):
		var body := node as DriveableVehicle
		if body == null or body == car:
			continue
		var gap: float = body.global_position.distance_to(car.global_position)
		if gap < 12.0:
			neighbours += " %s(%.1fm,%.1f)" % [body.name, gap, body.speed]
	var probe := "speed %.2f reason '%s' lane %.2f over %s near:%s" % [
		car.speed, str(car.call("yield_reason")), float(car.call("lane_offset")),
		str(car.call("is_overtaking")), neighbours]
	_check(car.speed > 0.5, "the car pulls away on green [" + probe + "]")
	_restore_parked(moved)
	game.player.global_position = ChapterManager.get_spawn_position()
	await _frames(4)


## Phase 24: the clock-tower safe, the last 2024 job.
func _check_heist(game: Node) -> void:
	var safes: Array = get_tree().get_nodes_in_group("heist_safe")
	_check(safes.size() == 1, "the yard safe waits in 2024")
	if safes.is_empty():
		return
	var safe: Node3D = safes[0] as Node3D
	_check(not bool(safe.call("is_open")), "the safe starts shut")
	game.player.global_position = safe.global_position + Vector3(0.0, 0.0, 1.8)
	await _frames(6)
	InputManager.interact_pressed = true
	await _frames(8)
	if not bool(safe.call("is_cracking")) and not bool(safe.call("is_open")):
		safe.call("interact", game.player)
		await _frames(4)
	_check(bool(safe.call("is_cracking")) or bool(safe.call("is_open")),
		"E starts working the lock")
	await get_tree().create_timer(3.4).timeout
	_check(bool(safe.call("is_open")), "the safe opens after the work")
	_check(not bool(safe.call("is_cracking")), "and the work is finished")
	await _frames(6)
	_check(int(game.pursuit.wanted_level) >= 1, "opening it brings the police")
	game.pursuit.call("clear")
	game.player.global_position = ChapterManager.get_spawn_position()
	await _frames(4)


## Phase 25: the automatic rifle holds down, the shotgun throws a pattern.
func _check_guns(game: Node) -> void:
	var combat: PlayerCombat = game.player.combat
	var shotgun_pickup: WeaponPickup = null
	var auto_pickup: WeaponPickup = null
	for node in get_tree().get_nodes_in_group("weapon_pickup"):
		var drop := node as WeaponPickup
		if drop == null:
			continue
		if drop.weapon_kind == "shotgun":
			shotgun_pickup = drop
		elif drop.weapon_kind == "auto_rifle":
			auto_pickup = drop
	_check(shotgun_pickup != null, "a shotgun waits in the 2024 market")
	_check(auto_pickup != null, "and an automatic rifle beside it")
	game.player.global_position = ChapterManager.get_spawn_position()
	await _frames(4)
	# --- the shotgun ---------------------------------------------------
	if shotgun_pickup != null:
		game.player.global_position = shotgun_pickup.global_position + Vector3(0.0, 0.5, 1.2)
		await _frames(6)
		InputManager.interact_pressed = true
		await _frames(8)
		if combat.weapon_kind != "shotgun":
			if is_instance_valid(shotgun_pickup):
				shotgun_pickup.call("interact", game.player)
			await _frames(4)
	_check(combat.weapon_kind == "shotgun", "E picks the shotgun up")
	# One shell, eight pellets, no target: it still fires.
	await get_tree().create_timer(0.5).timeout
	var ammo_before: int = combat.ammo
	var shots_before: int = combat.shots
	var flashes_before: int = combat.flashes
	combat.attack()
	await _frames(3)
	_check(combat.ammo == ammo_before - 1, "a shotgun blast spends one shell")
	_check(combat.shots == shots_before + 1, "one press is one shot")
	_check(combat.flashes == flashes_before + 1, "the muzzle flashes")
	# Now a hostile in front: several pellets find it.
	var scene: PackedScene = load("res://scenes/combat/enemy_fighter.tscn")
	var dummy: EnemyFighter = null
	if scene != null:
		dummy = scene.instantiate() as EnemyFighter
		if dummy != null:
			dummy.enemy_type = "mastan"
			game.add_child(dummy)
			game.player.global_position = ChapterManager.get_spawn_position()
			await _frames(2)
			var spot: Vector3 = game.player.global_position + Vector3(0.0, 0.0, -4.0)
			dummy.global_position = spot
			# Face the target, the way the punch animation does.
			var model: Node = game.player.get_node_or_null("Model")
			if model is Node3D:
				(model as Node3D).rotation.y = atan2(
					spot.x - game.player.global_position.x, spot.z - game.player.global_position.z)
			await _frames(4)
			CombatSystem.heal_player(9999.0)
			await get_tree().create_timer(0.9).timeout
			var health_before: float = dummy.health
			combat.attack()
			await _frames(4)
			_check(int(combat.last_hits) >= 2, "the pattern lands more than one pellet")
			_check(dummy.health < health_before, "and the hostile takes the damage")
			dummy.queue_free()
			await _frames(2)
	# --- the automatic rifle -------------------------------------------
	if auto_pickup != null and is_instance_valid(auto_pickup):
		game.player.global_position = auto_pickup.global_position + Vector3(0.0, 0.5, 1.2)
		await _frames(6)
		InputManager.interact_pressed = true
		await _frames(8)
		if combat.weapon_kind != "auto_rifle":
			auto_pickup.call("interact", game.player)
			await _frames(4)
	_check(combat.weapon_kind == "auto_rifle", "the automatic rifle is in hand")
	CombatSystem.heal_player(9999.0)
	# Let the shotgun's long cooldown clear before judging the cadence.
	await get_tree().create_timer(1.0).timeout
	CombatSystem.heal_player(9999.0)
	var held_before: int = combat.shots
	var belt_before: int = combat.ammo
	Input.action_press("attack")
	await _frames(70)
	Input.action_release("attack")
	await _frames(3)
	_check(combat.shots - held_before >= 3, "holding the button keeps firing")
	_check(combat.ammo < belt_before, "and it spends the belt")
	combat.switch_to_fists()
	await _frames(2)
	game.player.global_position = ChapterManager.get_spawn_position()
	await _frames(4)


## Phase 25: the car tells you what it is doing — brakes, lean, tyre smoke.
func _check_car_feedback(game: Node) -> void:
	var car: DriveableVehicle = null
	for node in get_tree().get_nodes_in_group("vehicle"):
		var body := node as DriveableVehicle
		# A parked car: traffic would drive away mid-check.
		if body != null and not body.is_wrecked and not body.autopilot:
			car = body
			break
	_check(car != null, "there is a car to watch")
	if car == null:
		return
	car.set("speed", 0.0)
	car.call("update_feedback", 0.05)
	_check(not bool(car.call("brake_lights_on")), "a parked car shows no brake lights")
	car.set("speed", 9.0)
	car.call("update_feedback", 0.05)
	car.set("speed", 3.0)
	car.call("update_feedback", 0.05)
	_check(bool(car.call("brake_lights_on")), "braking lights the tail lamps")
	_check(absf(float(car.call("model_tilt"))) > 0.0, "and the nose dips")
	var puffs_before: int = int(car.call("smoke_puff_count"))
	car.call("spawn_smoke_puff")
	car.call("spawn_smoke_puff")
	await _frames(3)
	_check(int(car.call("smoke_puff_count")) == puffs_before + 2,
		"a sliding rear end lays tyre smoke")
	car.set("speed", 0.0)
	car.call("update_feedback", 0.05)
	await _frames(50)
	_check(not bool(car.call("brake_lights_on")), "the lamps go out again")
	await _frames(4)


## Push every vehicle that is not in `keep` far down the map and remember
## where it was. Traffic checks measure one car at a time, and since Phase 26
## a car will queue behind anything stopped in its lane. Returns the notebook.
func _park_everyone_but(keep: Array) -> Array:
	var moved: Array = []
	for node in get_tree().get_nodes_in_group("vehicle"):
		var body := node as DriveableVehicle
		if body == null or not is_instance_valid(body):
			continue
		if keep.has(body) or body.driver != null:
			continue
		moved.append([body, body.global_position, body.rotation.y, body.autopilot])
		body.global_position += Vector3(0.0, 0.0, -120.0)
		body.set("speed", 0.0)
	return moved


## Put every car of a notebook back, exactly where and how it was found.
func _restore_parked(moved: Array) -> void:
	for entry in moved:
		var body := entry[0] as DriveableVehicle
		if body == null or not is_instance_valid(body):
			continue
		body.global_position = entry[1]
		body.rotation.y = float(entry[2])
		body.set("speed", 0.0)
		body.set("autopilot", bool(entry[3]))


## Phase 26: traffic keeps a lane, queues behind a stopped car, passes a slow
## one, and gives way on the zebra.
func _check_traffic_lanes(game: Node) -> void:
	var cars: Array = []
	for node in game.traffic.get_children():
		var car := node as DriveableVehicle
		if car != null and car.autopilot:
			cars.append(car)
	_check(cars.size() >= 2, "two traffic cars to watch")
	if cars.size() < 2:
		return
	var lead: DriveableVehicle = cars[0]
	var other: DriveableVehicle = cars[1]
	# Remember the street so the rest of the run finds it where it left it.
	var saved: Array = []
	for car in cars:
		var body := car as DriveableVehicle
		saved.append([body, body.global_position, body.rotation.y])
	game.player.global_position = ChapterManager.get_spawn_position()
	game.traffic_signal.call("force_phase", "green")
	await _frames(4)
	# Keep the player clear of the zebra while the queue is measured.
	var zebra: Node3D = null
	for node in get_tree().get_nodes_in_group("pedestrian_crossing"):
		zebra = node as Node3D
		break
	if zebra != null:
		game.player.global_position = zebra.global_position + Vector3(0.0, 0.6, 30.0)
	# Park everything else out of the way for these measurements, and put the
	# lead car back in its own lane if it happened to be mid-pass.
	var parked: Array = _park_everyone_but([lead, other])
	lead.set("_lane_side", 1.0)
	lead.set("_overtake_timer", 0.0)
	lead.set("_overtake_cooldown", 99.0)
	lead.set("speed", 0.0)
	await _frames(4)
	_check(absf(float(lead.call("lane_offset")) - DriveableVehicle.LANE_OFFSET) < 0.01,
		"a traffic car keeps to its lane [%.2f]" % float(lead.call("lane_offset")))
	# --- queue ---------------------------------------------------------
	var forward: Vector3 = lead.global_transform.basis.z
	forward.y = 0.0
	if forward.length() < 0.01:
		forward = Vector3(0.0, 0.0, 1.0)
	forward = forward.normalized()
	# A stopped car: it is not on autopilot for the measurement, so it stays put.
	other.set("autopilot", false)
	other.global_position = lead.global_position + forward * 4.0
	other.set("speed", 0.0)
	lead.set("speed", 0.0)
	lead.set("_overtake_cooldown", 99.0)
	await _frames(20)
	_check(str(lead.call("yield_reason")) == "queue",
		"it queues behind a stopped car [reason '%s', lane %.2f, overtaking %s]" % [
			str(lead.call("yield_reason")), float(lead.call("lane_offset")),
			str(lead.call("is_overtaking"))])
	# --- overtake ------------------------------------------------------
	other.global_position = lead.global_position + forward * 6.0
	other.set("speed", 1.5)
	lead.set("speed", 6.0)
	lead.set("_overtake_cooldown", 0.0)
	await _frames(20)
	_check(bool(lead.call("is_overtaking")), "a slow car ahead is worth passing")
	_check(float(lead.call("lane_offset")) < 0.0, "and the pass swings into the far lane")
	# --- zebra crossing ------------------------------------------------
	lead.set("_overtake_cooldown", 99.0)
	other.global_position = other.global_position + Vector3(0.0, 0.0, -90.0)
	other.set("autopilot", true)
	game.traffic_signal.call("force_phase", "green")
	var crossing: Node3D = null
	for node in get_tree().get_nodes_in_group("pedestrian_crossing"):
		crossing = node as Node3D
		break
	_check(crossing != null, "the city has a zebra crossing")
	if crossing != null:
		_check(not bool(crossing.call("is_occupied")), "nobody is on it yet")
		lead.global_position = crossing.global_position + Vector3(0.0, 0.3, 5.0)
		var to_zebra: Vector3 = crossing.global_position - lead.global_position
		to_zebra.y = 0.0
		lead.rotation.y = atan2(to_zebra.x, to_zebra.z)
		game.player.global_position = crossing.global_position + Vector3(0.0, 0.6, 0.0)
		await _frames(12)
		_check(bool(crossing.call("is_occupied")), "the player is standing on the stripes")
		_check(str(lead.call("yield_reason")) == "pedestrian",
			"and the car coming up to it brakes")
		game.player.global_position = ChapterManager.get_spawn_position()
		await _frames(10)
		_check(not bool(crossing.call("is_occupied")), "the crossing clears again")
	# Put the street back the way it was.
	_restore_parked(parked)
	for entry in saved:
		var body := entry[0] as DriveableVehicle
		if body != null and is_instance_valid(body):
			body.global_position = entry[1]
			body.rotation.y = float(entry[2])
			body.set("speed", 0.0)
			body.set("_overtake_cooldown", 0.0)
			body.set("autopilot", true)
	game.player.global_position = ChapterManager.get_spawn_position()
	await _frames(6)
