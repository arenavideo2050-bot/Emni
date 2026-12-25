class_name BlackoutDrill
extends Node
## BlackoutDrill — the air-raid siren and the dark (Phase 17).
##
## In 1971 the camp goes dark at irregular intervals. The siren sounds, the
## sun and the ambient light drop to almost nothing for a few seconds, and
## anyone caught out in the open *beyond the sandbags* is spotted by a
## patrol and gets one star. Standing near a tent, the well or the safehouse
## keeps you invisible. Nothing here can fail a mission: the worst case is a
## short chase.
##
## The dimming is applied through TimeOfDay (set_dimmed), so the clock and
## the drill never fight over the same light.

signal blackout_changed(active: bool)

const FIRST_DELAY := 24.0
const MIN_GAP := 55.0
const MAX_GAP := 85.0
const DURATION := 22.0
const GRACE := 6.0
const SHELTER_RADIUS := 7.0
const OPEN_RADIUS := 18.0

## The drill has no interaction of its own; the field keeps the player's
## interaction scan from ever offering a prompt for it.
var interact_distance: float = 0.0

var _active: bool = false
var _enabled: bool = false
var _time_left: float = 0.0
var _gap: float = FIRST_DELAY
var _grace_left: float = GRACE
var _spotted: bool = false
var _clock: TimeOfDay = null


func set_chapter(chapter_id: String) -> void:
	_enabled = chapter_id == "chapter_1971"
	set_process(_enabled)
	_end(false)


func configure(clock: TimeOfDay) -> void:
	_clock = clock


func is_blackout_active() -> bool:
	return _active


func time_left() -> float:
	return _time_left


## Next siren in this many seconds (0 while a drill is running).
func time_to_next() -> float:
	if _active:
		return 0.0
	return _gap


func _process(delta: float) -> void:
	if not _enabled:
		return
	if _active:
		_tick_drill(delta)
		return
	_gap = maxf(_gap - delta, 0.0)
	if _gap <= 0.0:
		start_drill()


## Public so the tests and the playthrough can call a drill on demand.
func start_drill() -> void:
	if _active:
		return
	_active = true
	_spotted = false
	_time_left = DURATION
	_grace_left = GRACE
	if _clock != null:
		_clock.set_dimmed(true)
	_toast("hud_blackout_start", int(DURATION))


func end_drill() -> void:
	_end(true)


func _end(schedule: bool) -> void:
	var was_active := _active
	_active = false
	_time_left = 0.0
	_gap = randf_range(MIN_GAP, MAX_GAP) if schedule else FIRST_DELAY
	if _clock != null:
		_clock.set_dimmed(false)
	if was_active:
		if schedule:
			_toast("hud_blackout_clear")
		blackout_changed.emit(false)


func _tick_drill(delta: float) -> void:
	_time_left = maxf(_time_left - delta, 0.0)
	if _time_left <= 0.0:
		_end(true)
		return
	if _spotted:
		return
	var player := _player_body()
	if player == null:
		return
	if _under_cover(player):
		# Back under canvas: the grace clock refills.
		_grace_left = GRACE
		return
	if Vector2(player.global_position.x, player.global_position.z).length() <= OPEN_RADIUS:
		return
	_grace_left = maxf(_grace_left - delta, 0.0)
	if _grace_left > 0.0:
		return
	_spotted = true
	var pursuit := get_tree().get_first_node_in_group("pursuit")
	if pursuit != null and pursuit.has_method("raise_heat") and int(pursuit.get("wanted_level")) < 1:
		pursuit.call("raise_heat", 1)
	_toast("hud_blackout_spot")


func _under_cover(player: Node3D) -> bool:
	for node in get_tree().get_nodes_in_group("shelter"):
		var shelter := node as Node3D
		if shelter == null:
			continue
		if Vector2(player.global_position.x, player.global_position.z) \
				.distance_to(Vector2(shelter.global_position.x, shelter.global_position.z)) <= SHELTER_RADIUS:
			return true
	return false


func _player_body() -> Node3D:
	for node in get_tree().get_nodes_in_group("player"):
		var body := node as Node3D
		if body != null:
			return body
	return null


func _toast(key: String, amount: int = 0) -> void:
	if not is_inside_tree():
		return
	var text := tr(key) % amount if amount > 0 else tr(key)
	get_tree().call_group("hud", "show_toast", text)
	if amount > 0:
		AudioManager.play_radio()
