extends Node
## AudioManager — tiny pooled SFX player + bus volume control.
##
## Phase 1 ships without audio assets. play_sfx() silently no-ops when
## the file does not exist yet, so gameplay code can call it freely and
## Phase 5 only has to drop files into assets/audio/ (see
## documentation/PHASE_1_PLAN.md). Music streaming arrives in Phase 5.

const MAX_PLAYERS := 8

var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	for i in MAX_PLAYERS:
		var player := AudioStreamPlayer.new()
		player.bus = "SFX"
		add_child(player)
		_players.append(player)


func play_sfx(path: String, bus: String = "SFX") -> void:
	if not FileAccess.file_exists(path):
		return  # No asset yet — stay silent instead of crashing.
	var stream := load(path) as AudioStream
	if stream == null:
		return
	var player := _players[_next]
	_next = (_next + 1) % MAX_PLAYERS
	player.stream = stream
	player.bus = bus
	player.play()


func set_volume_db(bus_name: String, db: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, db)
		AudioServer.set_bus_mute(idx, db <= -60.0)


func get_volume_db(bus_name: String) -> float:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx >= 0:
		return AudioServer.get_bus_volume_db(idx)
	return 0.0
