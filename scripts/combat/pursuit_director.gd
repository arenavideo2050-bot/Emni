class_name PursuitDirector
extends Node3D
## PursuitDirector — the wanted level and the chasers it sends.
##
## Phase 9 "heat": every gunshot raises heat. While the player is driving
## a patrol jeep spawns behind them and shoots at the car; on foot (heat 2
## and up) a pair of armed pursuers come after them. Drive out of sight
## for a few seconds, or outlast the heat timer, and the level drops.
##
## Pursuers are kept in their own "pursuer" group on top of "enemy" /
## "vehicle", so mission counting still only looks at the encounter the
## CombatDirector spawned.

signal wanted_changed(level: int)

const PURSUIT_SCENE: PackedScene = preload("res://scenes/vehicles/pursuit_vehicle.tscn")
const ENEMY_SCENE: PackedScene = preload("res://scenes/combat/enemy_fighter.tscn")
const HELI_SCENE: PackedScene = preload("res://scenes/vehicles/patrol_helicopter.tscn")
const PATROL_BOAT_SCRIPT: GDScript = preload("res://scripts/vehicles/patrol_boat.gd")

const MAX_WANTED := 5
const HEAT_SECONDS := 26.0
const SPAWN_DELAY := 2.0
const CHASE_RESPAWN := 7.0
const SPAWN_DISTANCE := 17.0
## Phase 22: police work in states. They pursue while they can see you, search
## your last known position when the trail goes cold, and give up after that.
const SIGHT_RANGE := 58.0
const SIGHT_LOST_TIME := 4.0
const SEARCH_TIME := 20.0
## For a few seconds after a crime, dispatch knows exactly where you are.
const DISPATCH_TIME := 3.0
## Standing this close to where they last saw you keeps you spotted.
const SEEN_STAY_RANGE := 18.0
const NIGHT_SIGHT_FACTOR := 0.68
const ESCAPE_RANGE := 42.0
const ESCAPE_SECONDS := 6.0
const MAX_FOOT := 3
## Phase 19 — the top of the scale. At four stars the patrol blocks the road
## ahead of you; at five the helicopter's beam stops being a nuisance and
## starts calling people in.
const ROADBLOCK_LEVEL := 4
const ROADBLOCK_AHEAD := 26.0
const ROADBLOCK_COOLDOWN := 22.0
const ROADBLOCK_GUARDS := 2
const SPOTLIGHT_LEVEL := 5
const SPOTLIGHT_HOLD := 3.0
const SPOTLIGHT_COOLDOWN := 20.0
const SPOTLIGHT_WAVE := 2
## Phase 21 — the river has its own patrol. A hot boat draws a launch.
const WATER_PATROL_LEVEL := 1
const WATER_PATROL_MAX := 2
const WATER_SPAWN := 19.0
const WATER_RESPAWN := 4.0

var wanted_level: int = 0

var _heat_timer: float = 0.0
var _spawn_timer: float = 0.0
var _escape_timer: float = 0.0
var _pursuers: Array = []
var _heli: PatrolHelicopter = null
var _heli_hint_shown: bool = false
var _block_cooldown: float = 0.0
var _spot_timer: float = 0.0
var _spot_cooldown: float = 0.0
var _roadblocks: int = 0
var _waves_called: int = 0
var _water_patrol: Array = []
var _water_cooldown: float = 0.0
var _search_state: String = "clear"
var _last_known: Vector3 = Vector3.ZERO
var _sight_lost: float = 0.0
var _search_timer: float = 0.0
var _dispatch_timer: float = 0.0


func _ready() -> void:
	add_to_group("pursuit")


## A gunshot (or anything else loud) in public.
func raise_heat(amount: int = 1) -> void:
	if amount <= 0:
		return
	_heat_timer = HEAT_SECONDS
	_dispatch_timer = DISPATCH_TIME
	var before := wanted_level
	wanted_level = clampi(wanted_level + amount, 0, MAX_WANTED)
	if wanted_level != before:
		_spawn_timer = SPAWN_DELAY
		wanted_changed.emit(wanted_level)


## Everything stops: used when the player is knocked out and by tests.
func clear() -> void:
	_heat_timer = 0.0
	_spawn_timer = 0.0
	_escape_timer = 0.0
	var had := wanted_level
	wanted_level = 0
	_set_search_state("clear")
	_sight_lost = 0.0
	_search_timer = 0.0
	_dispatch_timer = 0.0
	_clear_pursuers()
	_despawn_helicopter()
	_despawn_water_patrol()
	if had != 0:
		wanted_changed.emit(0)


func chaser_count() -> int:
	var total := 0
	for node in _pursuers:
		if is_instance_valid(node) and node is PursuitVehicle:
			if not (node as PursuitVehicle).is_wrecked:
				total += 1
	return total


func foot_count() -> int:
	var total := 0
	for node in _pursuers:
		if is_instance_valid(node) and node is EnemyFighter:
			if not (node as EnemyFighter).is_dead:
				total += 1
	return total


func _process(delta: float) -> void:
	_prune()
	_block_cooldown = maxf(_block_cooldown - delta, 0.0)
	_spot_cooldown = maxf(_spot_cooldown - delta, 0.0)
	var player := _player_body()
	_update_helicopter(player)
	_update_spotlight(player, delta)
	_update_water_patrol(player, delta)
	if wanted_level <= 0 or player == null:
		return
	_heat_timer = maxf(_heat_timer - delta, 0.0)
	_update_search(player, delta)
	var driving := _driving_vehicle(player) != null
	var near := _nearest_distance(player)
	_spawn_timer = maxf(_spawn_timer - delta, 0.0)

	# Four stars: the road ahead gets a jeep across it and two armed men.
	if wanted_level >= ROADBLOCK_LEVEL and _block_cooldown <= 0.0 and player != null:
		_spawn_roadblock(player)

	if _spawn_timer <= 0.0:
		if driving and chaser_count() < wanted_level:
			_spawn_chaser(player)
			_spawn_timer = CHASE_RESPAWN
		elif not driving and wanted_level >= 2 and foot_count() < mini(wanted_level - 1, MAX_FOOT):
			_spawn_foot(player)
			_spawn_timer = CHASE_RESPAWN

	# Out of sight long enough, or nobody left looking for you.
	if near > ESCAPE_RANGE:
		_escape_timer += delta
		if _escape_timer >= ESCAPE_SECONDS:
			_escape_timer = 0.0
			_set_wanted(wanted_level - 1)
	else:
		_escape_timer = 0.0
	if _heat_timer <= 0.0 and near > 26.0:
		_set_wanted(wanted_level - 1)


func _set_wanted(level: int) -> void:
	var clamped := clampi(level, 0, MAX_WANTED)
	if clamped == wanted_level:
		return
	wanted_level = clamped
	if wanted_level == 0:
		_clear_pursuers()
		_despawn_helicopter()
		_despawn_water_patrol()
		_set_search_state("clear")
	wanted_changed.emit(wanted_level)


## 1971 only: a searchlight helicopter at two stars and up. Its beam
## keeps the heat alive (see _update_helicopter), so it has to be shaken
## off rather than waited out.
func _update_helicopter(player: Node3D) -> void:
	var wanted_heli := wanted_level >= 2 \
		and SaveSystem.get_current_chapter() == "chapter_1971"
	if not wanted_heli:
		_despawn_helicopter()
		return
	if player == null:
		return
	if _heli == null or not is_instance_valid(_heli):
		var heli := HELI_SCENE.instantiate() as PatrolHelicopter
		if heli == null:
			return
		add_child(heli)
		heli.target = player
		heli.global_position = player.global_position + Vector3(0.0, 13.0, 7.0)
		_heli = heli
		if is_inside_tree() and not _heli_hint_shown:
			_heli_hint_shown = true
			get_tree().call_group("hud", "show_toast", tr("hud_helicopter_hint"))
		return
	if not is_instance_valid(_heli):
		_heli = null
		return
	# The beam keeps you hot: the wanted level cannot cool while it is on you.
	if _heli.is_lit:
		_heat_timer = maxf(_heat_timer, 6.0)
		_escape_timer = 0.0


## A roadblock is a wrecked-looking jeep across the road plus two guards.
## It is spawned ahead of the player, so driving on means passing it.
func _spawn_roadblock(player: Node3D) -> void:
	_block_cooldown = ROADBLOCK_COOLDOWN
	_roadblocks += 1
	var heading := _heading(player)
	var spot := player.global_position + heading * ROADBLOCK_AHEAD
	spot.y = player.global_position.y + 0.3
	var vehicle := PURSUIT_SCENE.instantiate() as PursuitVehicle
	if vehicle != null:
		add_child(vehicle)
		vehicle.global_position = spot
		# Sideways across the road: the arm of the roadblock.
		vehicle.rotation.y = atan2(heading.x, heading.z) + PI * 0.5
		vehicle.chase_target = null
		vehicle.autopilot = false
		vehicle.add_to_group("pursuer")
		vehicle.add_to_group("roadblock")
		vehicle.wrecked.connect(_on_pursuer_wrecked.bind(vehicle))
		_pursuers.append(vehicle)
	for i in ROADBLOCK_GUARDS:
		var enemy := ENEMY_SCENE.instantiate() as EnemyFighter
		if enemy == null:
			continue
		enemy.enemy_type = "razakar" if SaveSystem.get_current_chapter() == "chapter_1971" \
			else ("soldier" if SaveSystem.get_current_chapter() == "chapter_1969" else "mastan")
		enemy.encounter_id = ""
		add_child(enemy)
		enemy.global_position = spot + Vector3(1.6 * float(i) - 0.8, 0.6, 1.2)
		enemy.add_to_group("pursuer")
		enemy.add_to_group("roadblock")
		_pursuers.append(enemy)
	if is_inside_tree():
		get_tree().call_group("hud", "show_toast", tr("hud_roadblock"))
		AudioManager.play_radio()


## Five stars: hold the beam on the player for SPOTLIGHT_HOLD and the
## helicopter calls in a wave. This is the price of the last extra star.
func _update_spotlight(player: Node3D, delta: float) -> void:
	if wanted_level < SPOTLIGHT_LEVEL or _heli == null or not is_instance_valid(_heli):
		_spot_timer = 0.0
		return
	if not _heli.is_lit:
		_spot_timer = maxf(_spot_timer - delta, 0.0)
		return
	if player == null or _spot_cooldown > 0.0:
		return
	_spot_timer += delta
	if _spot_timer < SPOTLIGHT_HOLD:
		return
	_spot_timer = 0.0
	_spot_cooldown = SPOTLIGHT_COOLDOWN
	_waves_called += 1
	for i in SPOTLIGHT_WAVE:
		_spawn_foot(player)
	if is_inside_tree():
		get_tree().call_group("hud", "show_toast", tr("hud_spotlight_wave"))
		AudioManager.play_radio()


## How many roadblocks have been set — exposed for the tests.
func roadblock_count() -> int:
	var total := 0
	for node in get_tree().get_nodes_in_group("roadblock"):
		var body := node as Node3D
		if body != null and is_instance_valid(body):
			total += 1
	return total


## How many spotlight waves have been called — exposed for the tests.
func spotlight_waves() -> int:
	return _waves_called


## A boat on the water at any heat draws a launch (Phase 21). It chases the
## hull the player is in and shoots holes in it; leave the water and it goes.
func _update_water_patrol(player: Node3D, delta: float) -> void:
	_water_cooldown = maxf(_water_cooldown - delta, 0.0)
	_prune_water_patrol()
	if player == null:
		_despawn_water_patrol()
		return
	var boat := _driving_vehicle(player) as RowBoat
	if boat == null or wanted_level < WATER_PATROL_LEVEL:
		_despawn_water_patrol()
		return
	var limit := mini(int(wanted_level), WATER_PATROL_MAX)
	if _water_patrol.size() >= limit or _water_cooldown > 0.0:
		return
	_water_cooldown = WATER_RESPAWN
	var patrol := PATROL_BOAT_SCRIPT.new() as PatrolBoat
	if patrol == null:
		return
	add_child(patrol)
	var side := 1.0 if _water_patrol.size() % 2 == 0 else -1.0
	var spot := boat.global_position + Vector3(WATER_SPAWN * side, 0.0, 0.0)
	spot.x = clampf(spot.x, -28.0, 28.0)
	spot.z = clampf(spot.z, -38.5, -25.0)
	spot.y = 0.16
	patrol.global_position = spot
	patrol.chase_target = boat
	_water_patrol.append(patrol)
	if is_inside_tree():
		get_tree().call_group("hud", "show_toast", tr("hud_patrol_boat"))
		AudioManager.play_radio()


func _prune_water_patrol() -> void:
	var alive: Array = []
	for node in _water_patrol:
		if is_instance_valid(node) and not (node as Node).is_queued_for_deletion():
			alive.append(node)
	_water_patrol = alive


func _despawn_water_patrol() -> void:
	for node in _water_patrol:
		if is_instance_valid(node):
			(node as Node).queue_free()
	_water_patrol.clear()


## How many launches are on the water — exposed for the tests.
func water_patrol_count() -> int:
	return _water_patrol.size()


## "pursuing" while a unit has eyes on you, "searching" while they sweep
## where you were last seen, "clear" when nobody is looking.
func _update_search(player: Node3D, delta: float) -> void:
	# Right after a crime dispatch knows where you are, even before a unit
	# has rounded the corner: that window is what "pursuing" means.
	if _dispatch_timer > 0.0:
		_dispatch_timer = maxf(_dispatch_timer - delta, 0.0)
		_last_known = player.global_position
		_sight_lost = 0.0
		_search_timer = 0.0
		_set_search_state("pursuing")
		return
	if _can_see(player):
		_last_known = player.global_position
		_sight_lost = 0.0
		_search_timer = 0.0
		_set_search_state("pursuing")
		return
	_sight_lost += delta
	if _sight_lost < SIGHT_LOST_TIME:
		return
	_search_timer += delta
	if _search_timer < SEARCH_TIME:
		_set_search_state("searching")
		return
	# The trail is cold: the patrol starts forgetting you a star at a time.
	_set_search_state("clear")
	_sight_lost = 0.0
	_search_timer = 0.0
	if wanted_level > 0:
		_set_wanted(wanted_level - 1)


func _can_see(player: Node3D) -> bool:
	if player == null:
		return false
	var reach := SIGHT_RANGE
	# At night a searchlight is worth more than eyes.
	var clock := get_tree().get_first_node_in_group("time_of_day")
	if clock != null and clock.has_method("night_factor"):
		var night := clampf(float(clock.call("night_factor")), 0.0, 1.0)
		reach *= lerpf(1.0, NIGHT_SIGHT_FACTOR, night)
	# Any unit of ours inside sight range has eyes on the player.
	for node in _pursuers:
		var body := node as Node3D
		if body == null or not is_instance_valid(body):
			continue
		if body.global_position.distance_to(player.global_position) < reach:
			return true
	# Or the player is still standing where they were last seen.
	if _last_known != Vector3.ZERO \
			and player.global_position.distance_to(_last_known) < SEEN_STAY_RANGE:
		return true
	return false


func _set_search_state(state: String) -> void:
	if state == _search_state:
		return
	_search_state = state
	if not is_inside_tree():
		return
	var text := ""
	match state:
		"searching":
			text = tr("hud_search_state_searching")
		"pursuing":
			text = tr("hud_search_state_pursuing")
	get_tree().call_group("hud", "set_search_state", text)


func search_state() -> String:
	return _search_state


func last_known_position() -> Vector3:
	return _last_known


func _despawn_helicopter() -> void:
	if _heli != null and is_instance_valid(_heli):
		(_heli as Node).queue_free()
	_heli = null


func _spawn_chaser(player: Node3D) -> void:
	var vehicle := PURSUIT_SCENE.instantiate() as PursuitVehicle
	if vehicle == null:
		return
	var heading := _heading(player)
	var spot := player.global_position - heading * SPAWN_DISTANCE
	spot += Vector3(heading.z, 0.0, -heading.x) * 2.5
	spot.y = player.global_position.y + 0.35
	add_child(vehicle)
	vehicle.global_position = spot
	vehicle.rotation.y = atan2(heading.x, heading.z)
	vehicle.chase_target = player
	vehicle.add_to_group("pursuer")
	vehicle.wrecked.connect(_on_pursuer_wrecked.bind(vehicle))
	_pursuers.append(vehicle)


func _spawn_foot(player: Node3D) -> void:
	var enemy := ENEMY_SCENE.instantiate() as EnemyFighter
	if enemy == null:
		return
	var chapter := SaveSystem.get_current_chapter()
	enemy.enemy_type = "razakar" if chapter == "chapter_1971" \
		else ("soldier" if chapter == "chapter_1969" else "mastan")
	enemy.encounter_id = ""
	var heading := _heading(player)
	var spot := player.global_position - heading * 13.0
	spot += Vector3(heading.z, 0.0, -heading.x) * 2.0
	spot.y = player.global_position.y + 0.6
	add_child(enemy)
	enemy.global_position = spot
	enemy.add_to_group("pursuer")
	_pursuers.append(enemy)


func _on_pursuer_wrecked(vehicle: PursuitVehicle) -> void:
	_pursuers.erase(vehicle)


func _prune() -> void:
	var alive: Array = []
	for node in _pursuers:
		if is_instance_valid(node):
			alive.append(node)
	_pursuers = alive


func _clear_pursuers() -> void:
	for node in _pursuers:
		if is_instance_valid(node):
			(node as Node).queue_free()
	_pursuers.clear()


func _player_body() -> Node3D:
	for node in get_tree().get_nodes_in_group("player"):
		var body := node as Node3D
		if body != null:
			return body
	return null


func _driving_vehicle(body: Node3D) -> Node3D:
	if not body.has_method("current_vehicle"):
		return null
	var wheel: Variant = body.call("current_vehicle")
	if wheel is Node3D and is_instance_valid(wheel):
		return wheel as Node3D
	return null


func _heading(body: Node3D) -> Vector3:
	var wheel := _driving_vehicle(body)
	if wheel != null:
		var forward := wheel.global_transform.basis.z
		forward.y = 0.0
		if forward.length() > 0.01:
			return forward.normalized()
	var model := body.get_node_or_null("Model")
	var yaw: float = 0.0
	if model is Node3D:
		yaw = (model as Node3D).rotation.y
	return Vector3(sin(yaw), 0.0, cos(yaw))


func _nearest_distance(player: Node3D) -> float:
	var best := 9999.0
	for node in _pursuers:
		if not is_instance_valid(node):
			continue
		var body := node as Node3D
		if body == null:
			continue
		best = minf(best, player.global_position.distance_to(body.global_position))
	return best
