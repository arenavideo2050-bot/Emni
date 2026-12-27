class_name CoverSystem
extends Node3D
## CoverSystem — walls you can actually use (Phase 23).
##
## Press **C** on foot next to a wall, car or crate: the player snaps to it,
## turns to face the threat and takes `COVER_MULTIPLIER 0.3` of incoming fire
## while tucked in. Shooting, aiming or walking away gives the cover up —
## `PlayerCombat.damage_multiplier()` asks here first, so the numbers and the
## fiction agree.
##
## The probe is eight rays around the player at chest height, so a wall to the
## side is as good as a wall in front. Nothing here is per-chapter: whatever
## is solid in the world is cover.

const COVER_RANGE := 2.6
const COVER_GAP := 0.7  ## how far off the wall the player stands
const COVER_MULTIPLIER := 0.3
const PEEK_TIME := 1.2  ## seconds of exposure after a shot
const LEAVE_DISTANCE := 1.6
const PROBE_HEIGHT := 1.1
const DIRECTIONS := 8

var _player: Node3D = null
var _in_cover: bool = false
var _cover_normal: Vector3 = Vector3.ZERO
var _cover_anchor: Vector3 = Vector3.ZERO
var _exposed_until: float = 0.0
var _prompt_shown: bool = false


func _ready() -> void:
	add_to_group("cover_system")


## Called by the game scene once the player exists.
func bind(player: Node3D) -> void:
	_player = player


func is_in_cover() -> bool:
	return _in_cover


func cover_normal() -> Vector3:
	return _cover_normal


## True while the player is exposed by their own shooting.
func is_peeking() -> bool:
	return Time.get_ticks_msec() < _exposed_until


## What the damage code multiplies by: 0.3 tucked in, 1.0 otherwise.
func damage_multiplier() -> float:
	if not _in_cover or is_peeking():
		return 1.0
	return COVER_MULTIPLIER


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("cover"):
		return
	if _player == null or not is_instance_valid(_player):
		return
	if _player.has_method("is_driving") and bool(_player.call("is_driving")):
		return
	if _player.get("input_locked") == true or DialogueSystem.is_active:
		return
	toggle_cover()
	get_viewport().set_input_as_handled()


## In cover → out; next to something solid → in.
func toggle_cover() -> bool:
	if _in_cover:
		leave_cover()
		return false
	return try_take_cover()


func try_take_cover() -> bool:
	var wall := _probe()
	if wall.length() < 0.01:
		return false
	_in_cover = true
	_cover_normal = wall
	_cover_anchor = _player.global_position
	# Face the wall: the wall normal points back at the player.
	if _cover_normal.length() > 0.05:
		_player.rotation.y = atan2(_cover_normal.x, _cover_normal.z)
	if is_inside_tree():
		get_tree().call_group("hud", "set_cover_state", tr("hud_cover_in"))
		AudioManager.play_door()
	return true


func leave_cover() -> void:
	if not _in_cover:
		return
	_in_cover = false
	_cover_normal = Vector3.ZERO
	_prompt_shown = false
	if is_inside_tree():
		get_tree().call_group("hud", "set_cover_state", "")


## A shot or an aim pulls the player out of cover for a moment.
func expose() -> void:
	if _in_cover:
		_exposed_until = Time.get_ticks_msec() + int(PEEK_TIME * 1000.0)


func _process(_delta: float) -> void:
	# Touch / gamepad: the button sets the flag, this drains it.
	if InputManager.cover_pressed:
		InputManager.cover_pressed = false
		if _player != null and not (_player.get("input_locked") == true):
			toggle_cover()
	if not _in_cover:
		return
	if _player == null or not is_instance_valid(_player):
		_in_cover = false
		return
	# Walk away and the cover is gone.
	if _player.global_position.distance_to(_cover_anchor) > LEAVE_DISTANCE:
		leave_cover()
		return
	if is_inside_tree():
		get_tree().call_group("hud", "set_cover_state",
			tr("hud_cover_exposed") if is_peeking() else tr("hud_cover_in"))


## The normal of the wall we are standing against, or ZERO when there is none.
func _probe() -> Vector3:
	if _player == null or not is_instance_valid(_player):
		return Vector3.ZERO
	var space: PhysicsDirectSpaceState3D = _player.get_world_3d().direct_space_state
	if space == null:
		return Vector3.ZERO
	var origin: Vector3 = _player.global_position + Vector3(0.0, PROBE_HEIGHT, 0.0)
	var best := Vector3.ZERO
	var best_distance := COVER_RANGE
	for i in DIRECTIONS:
		var angle := TAU * float(i) / float(DIRECTIONS)
		var direction := Vector3(cos(angle), 0.0, sin(angle))
		var query := PhysicsRayQueryParameters3D.create(
			origin, origin + direction * COVER_RANGE, 1)
		query.exclude = [_player.get_rid()] if _player is CollisionObject3D else []
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			continue
		var distance := origin.distance_to(hit["position"])
		if distance < best_distance:
			best_distance = distance
			var normal: Variant = hit.get("normal", direction)
			best = normal if normal is Vector3 else direction
	return best


## Step back from the wall by COVER_GAP — used by the tests and by snapping.
func cover_stands_at(wall_normal: Vector3) -> Vector3:
	if _player == null:
		return Vector3.ZERO
	return _player.global_position + wall_normal * COVER_GAP
