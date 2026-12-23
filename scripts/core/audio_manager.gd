extends Node
## AudioManager — pooled SFX player, dedicated voice/ambience players,
## bus volume control, and procedurally synthesized sounds.
##
## Real assets (dialogue voice acting, Phase 5) live in
## assets/audio/. play_sfx() silently no-ops when a file does not
## exist yet. Footsteps and wind ambience are synthesized in code so
## the game has sound even before any audio files are recorded.

const MAX_PLAYERS := 8
const SAMPLE_RATE := 22050

var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _voice_player: AudioStreamPlayer
var _ambience_player: AudioStreamPlayer
var _footstep_player: AudioStreamPlayer
var _footstep_stream: AudioStreamWAV
var _ambience_started := false
var _music_player: AudioStreamPlayer
var _music_path := ""


func _ready() -> void:
	for i in MAX_PLAYERS:
		var player := AudioStreamPlayer.new()
		player.bus = "SFX"
		add_child(player)
		_players.append(player)
	_voice_player = AudioStreamPlayer.new()
	_voice_player.bus = "SFX"
	add_child(_voice_player)
	_ambience_player = AudioStreamPlayer.new()
	_ambience_player.bus = "SFX"
	_ambience_player.volume_db = -24.0
	add_child(_ambience_player)
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Music"
	_music_player.volume_db = -8.0
	_music_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_music_player)
	_footstep_player = AudioStreamPlayer.new()
	_footstep_player.bus = "SFX"
	_footstep_player.volume_db = -16.0
	add_child(_footstep_player)


func play_sfx(path: String, bus: String = "SFX") -> void:
	if not ResourceLoader.exists(path):  # also true in exported builds
		return  # No asset yet — stay silent instead of crashing.
	var stream := load(path) as AudioStream
	if stream == null:
		return
	var player := _players[_next]
	_next = (_next + 1) % MAX_PLAYERS
	player.stream = stream
	player.bus = bus
	player.play()


## Play a dialogue voice line, cutting off any line still playing.
## Only called when the recorded file exists (Bengali locale).
func play_voice(path: String) -> void:
	if not ResourceLoader.exists(path):
		return
	var stream := load(path) as AudioStream
	if stream == null:
		return
	_voice_player.stop()
	_voice_player.stream = stream
	_voice_player.play()


## Loop an original theme (see tools/generate_music.py).
func play_music(path: String) -> void:
	if path == _music_path or not ResourceLoader.exists(path):
		return
	var stream := load(path) as AudioStreamWAV
	if stream == null:
		return
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = int(stream.get_length() * stream.mix_rate)
	_music_path = path
	_music_player.stream = stream
	_music_player.play()


func play_footstep() -> void:
	if _footstep_stream == null:
		_footstep_stream = _make_footstep_stream()
	_footstep_player.pitch_scale = randf_range(0.9, 1.1)
	_footstep_player.stream = _footstep_stream
	_footstep_player.play()


func start_ambience() -> void:
	if _ambience_started:
		return
	_ambience_started = true
	_ambience_player.stream = _make_ambience_stream()
	_ambience_player.play()


func _make_footstep_stream() -> AudioStreamWAV:
	# Short decaying noise burst, low-passed by averaging samples.
	var frames := int(SAMPLE_RATE * 0.12)
	var data := PackedByteArray()
	data.resize(frames)
	var smoothed := 0.0
	for i in frames:
		var decay := exp(-float(i) / (SAMPLE_RATE * 0.03))
		smoothed = smoothed * 0.7 + (randf_range(-1.0, 1.0) * decay) * 0.3
		data[i] = int(clampf(128.0 + smoothed * 90.0, 0.0, 255.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.data = data
	return stream


func _make_ambience_stream() -> AudioStreamWAV:
	# 4-second loop of heavily smoothed noise: gentle wind/dust.
	var frames := int(SAMPLE_RATE * 4.0)
	var data := PackedByteArray()
	data.resize(frames)
	var smoothed := 0.0
	for i in frames:
		smoothed = smoothed * 0.985 + randf_range(-1.0, 1.0) * 0.015
		data[i] = int(clampf(128.0 + smoothed * 60.0, 0.0, 255.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = frames
	stream.data = data
	return stream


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
