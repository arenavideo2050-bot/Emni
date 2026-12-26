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
var _impact_stream: AudioStreamWAV
var _whoosh_stream: AudioStreamWAV
var _shot_stream: AudioStreamWAV
var _door_stream: AudioStreamWAV
var _pickup_stream: AudioStreamWAV
var _engine_stream: AudioStreamWAV
var _horn_stream: AudioStreamWAV
var _siren_stream: AudioStreamWAV
var _radio_stream: AudioStreamWAV
var _spray_stream: AudioStreamWAV
var _rotor_stream: AudioStreamWAV
var _thunder_stream: AudioStreamWAV = null
var _skid_stream: AudioStreamWAV = null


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
	player.volume_db = 0.0
	player.pitch_scale = 1.0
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
## Phase 15: the theme that is looping right now ("" when silent).
func current_music_path() -> String:
	return _music_path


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


# --- Phase 7 combat sounds (synthesized, no external assets) -----------------

## Punch landing. `strength` 0..1 nudges the volume.
func play_impact(strength: float = 1.0) -> void:
	if _impact_stream == null:
		_impact_stream = _make_thump_stream()
	_play_stream(_impact_stream, lerpf(-12.0, 0.0, clampf(strength, 0.0, 1.0)), randf_range(0.88, 1.12))


## Air swipe when a punch starts.
func play_whoosh() -> void:
	if _whoosh_stream == null:
		_whoosh_stream = _make_whoosh_stream()
	_play_stream(_whoosh_stream, -14.0, randf_range(0.85, 1.15))


## Rifle crack for enemy fire.
func play_shot() -> void:
	if _shot_stream == null:
		_shot_stream = _make_shot_stream()
	_play_stream(_shot_stream, -8.0, randf_range(0.92, 1.06))


## Car / rickshaw door: a hollow thunk plus a latch click.
func play_door() -> void:
	if _door_stream == null:
		_door_stream = _make_door_stream()
	_play_stream(_door_stream, -6.0, randf_range(0.94, 1.06))


## Picking up a dropped weapon: a short rising two-tone.
func play_pickup() -> void:
	if _pickup_stream == null:
		_pickup_stream = _make_pickup_stream()
	_play_stream(_pickup_stream, -9.0, randf_range(0.97, 1.03))


## Engine catching when the player gets behind the wheel.
func play_engine() -> void:
	if _engine_stream == null:
		_engine_stream = _make_engine_stream()
	_play_stream(_engine_stream, -11.0, randf_range(0.95, 1.05))


## Two-tone horn: the universal sound of Dhaka traffic.
func play_horn() -> void:
	if _horn_stream == null:
		_horn_stream = _make_horn_stream()
	_play_stream(_horn_stream, -11.0, randf_range(0.98, 1.02))


## Patrol siren: a rising and falling wail, played in a loop by chasers.
func play_siren() -> void:
	if _siren_stream == null:
		_siren_stream = _make_siren_stream()
	_play_stream(_siren_stream, -13.0, randf_range(0.98, 1.02))


## Radio dispatch: static with a couple of clicks.
func play_radio() -> void:
	if _radio_stream == null:
		_radio_stream = _make_radio_stream()
	_play_stream(_radio_stream, -15.0, 1.0)


## Spray booth: pressurised hiss while the car is being repainted.
func play_spray() -> void:
	if _spray_stream == null:
		_spray_stream = _make_spray_stream()
	_play_stream(_spray_stream, -12.0, randf_range(0.96, 1.04))


## Helicopter rotor: a low, soft thump repeated while it is overhead.
func play_rotor() -> void:
	if _rotor_stream == null:
		_rotor_stream = _make_rotor_stream()
	_play_stream(_rotor_stream, -13.0, randf_range(0.94, 1.04))


## Phase 22: thunder rolls in behind a flash of lightning.
func play_thunder() -> void:
	if _thunder_stream == null:
		_thunder_stream = _make_thunder_stream()
	_play_stream(_thunder_stream, -7.0, randf_range(0.9, 1.1))


## Tyres letting go on the handbrake.
func play_skid() -> void:
	if _skid_stream == null:
		_skid_stream = _make_skid_stream()
	_play_stream(_skid_stream, -15.0, randf_range(0.92, 1.08))


func _make_thunder_stream() -> AudioStreamWAV:
	var frames := int(SAMPLE_RATE * 1.8)
	var data := PackedByteArray()
	data.resize(frames)
	var low := 0.0
	for i in frames:
		var t := float(i) / SAMPLE_RATE
		var env: float = minf(t / 0.08, 1.0) * exp(-t / 0.7)
		low = lerpf(low, randf_range(-1.0, 1.0), 0.04)
		var value := (low * 1.5 + sin(TAU * (44.0 - 12.0 * t) * t) * 0.45) * env
		data[i] = int(clampf(128.0 + value * 120.0, 0.0, 255.0))
	return _make_wav(data)


func _make_skid_stream() -> AudioStreamWAV:
	var frames := int(SAMPLE_RATE * 0.45)
	var data := PackedByteArray()
	data.resize(frames)
	for i in frames:
		var t := float(i) / SAMPLE_RATE
		var env: float = minf(t / 0.05, 1.0) * (1.0 - minf(t / 0.45, 1.0))
		var squeal := sin(TAU * (620.0 + 90.0 * sin(t * 40.0)) * t) * 0.35
		var value := (squeal + randf_range(-1.0, 1.0) * 0.5) * env
		data[i] = int(clampf(128.0 + value * 110.0, 0.0, 255.0))
	return _make_wav(data)


func _make_rotor_stream() -> AudioStreamWAV:
	var frames := int(SAMPLE_RATE * 0.32)
	var data := PackedByteArray()
	data.resize(frames)
	for i in frames:
		var t := float(i) / SAMPLE_RATE
		var env := exp(-t / 0.07)
		var tone := sin(TAU * (58.0 - 30.0 * t) * t) * 0.8
		var value := (tone + randf_range(-1.0, 1.0) * 0.25) * env
		data[i] = int(clampf(128.0 + value * 105.0, 0.0, 255.0))
	return _make_wav(data)


func _make_siren_stream() -> AudioStreamWAV:
	var frames := int(SAMPLE_RATE * 1.4)
	var data := PackedByteArray()
	data.resize(frames)
	var phase := 0.0
	for i in frames:
		var t := float(i) / SAMPLE_RATE
		var env := clampf(t / 0.06, 0.0, 1.0) * clampf((1.4 - t) / 0.18, 0.0, 1.0)
		var freq := 620.0 + 380.0 * sin(TAU * t / 1.4)
		phase += TAU * freq / float(SAMPLE_RATE)
		var value := (sin(phase) * 0.6 + sin(phase * 2.0) * 0.2) * env
		data[i] = int(clampf(128.0 + value * 95.0, 0.0, 255.0))
	return _make_wav(data)


func _make_radio_stream() -> AudioStreamWAV:
	var frames := int(SAMPLE_RATE * 0.45)
	var data := PackedByteArray()
	data.resize(frames)
	var smoothed := 0.0
	for i in frames:
		var t := float(i) / SAMPLE_RATE
		smoothed = smoothed * 0.5 + randf_range(-1.0, 1.0) * 0.5
		var env := clampf(t / 0.02, 0.0, 1.0) * clampf((0.45 - t) / 0.12, 0.0, 1.0)
		var click := sin(TAU * 1800.0 * t) * exp(-fmod(t, 0.15) / 0.01) * 0.3
		var value := (smoothed * 0.5 + click) * env
		data[i] = int(clampf(128.0 + value * 90.0, 0.0, 255.0))
	return _make_wav(data)


func _make_spray_stream() -> AudioStreamWAV:
	var frames := int(SAMPLE_RATE * 0.9)
	var data := PackedByteArray()
	data.resize(frames)
	var smoothed := 0.0
	for i in frames:
		var t := float(i) / SAMPLE_RATE
		var env := clampf(t / 0.05, 0.0, 1.0) * clampf((0.9 - t) / 0.2, 0.0, 1.0)
		smoothed = smoothed * 0.35 + randf_range(-1.0, 1.0) * 0.65
		var pulse := 0.62 + 0.38 * sin(TAU * 7.0 * t)
		data[i] = int(clampf(128.0 + smoothed * pulse * env * 85.0, 0.0, 255.0))
	return _make_wav(data)


func _make_horn_stream() -> AudioStreamWAV:
	var frames := int(SAMPLE_RATE * 0.34)
	var data := PackedByteArray()
	data.resize(frames)
	for i in frames:
		var t := float(i) / SAMPLE_RATE
		var env := clampf(t / 0.02, 0.0, 1.0) * clampf((0.34 - t) / 0.06, 0.0, 1.0)
		var value := 0.0
		for freq: float in [392.0, 494.0]:
			var phase := fmod(freq * t, 1.0)
			value += (1.0 if phase < 0.5 else -1.0) * 0.28
		data[i] = int(clampf(128.0 + value * env * 95.0, 0.0, 255.0))
	return _make_wav(data)


func _make_door_stream() -> AudioStreamWAV:
	var frames := int(SAMPLE_RATE * 0.22)
	var data := PackedByteArray()
	data.resize(frames)
	var smoothed := 0.0
	for i in frames:
		var t := float(i) / SAMPLE_RATE
		var env := exp(-t / 0.05)
		smoothed = smoothed * 0.9 + randf_range(-1.0, 1.0) * 0.1
		var tone := sin(TAU * 140.0 * t) * 0.45
		var latch := sin(TAU * 1400.0 * t) * exp(-t / 0.012) * 0.25
		var value := (smoothed * 3.0 + tone) * env + latch
		data[i] = int(clampf(128.0 + value * 110.0, 0.0, 255.0))
	return _make_wav(data)


func _make_pickup_stream() -> AudioStreamWAV:
	var frames := int(SAMPLE_RATE * 0.20)
	var data := PackedByteArray()
	data.resize(frames)
	for i in frames:
		var t := float(i) / SAMPLE_RATE
		var freq := 660.0 if t < 0.09 else 990.0
		var env := exp(-fmod(t, 0.09) / 0.05)
		var value := sin(TAU * freq * t) * env * 0.6
		data[i] = int(clampf(128.0 + value * 100.0, 0.0, 255.0))
	return _make_wav(data)


func _make_engine_stream() -> AudioStreamWAV:
	# Low, slightly detuned rumble that lifts like a starter motor.
	var frames := int(SAMPLE_RATE * 0.7)
	var data := PackedByteArray()
	data.resize(frames)
	for i in frames:
		var t := float(i) / SAMPLE_RATE
		var env := clampf(t / 0.12, 0.0, 1.0) * clampf((0.7 - t) / 0.25, 0.0, 1.0)
		var freq := lerpf(42.0, 68.0, clampf(t / 0.45, 0.0, 1.0))
		var tone := sin(TAU * freq * t) * 0.6 + sin(TAU * freq * 2.02 * t) * 0.25
		var value := (tone + randf_range(-1.0, 1.0) * 0.22) * env
		data[i] = int(clampf(128.0 + value * 105.0, 0.0, 255.0))
	return _make_wav(data)


func _play_stream(stream: AudioStream, volume_db: float, pitch: float = 1.0) -> void:
	var player := _players[_next]
	_next = (_next + 1) % MAX_PLAYERS
	player.stream = stream
	player.bus = "SFX"
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.play()


func _make_wav(data: PackedByteArray) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.data = data
	return stream


func _make_thump_stream() -> AudioStreamWAV:
	# Short falling sine + noise: a fist on cloth and bone.
	var frames := int(SAMPLE_RATE * 0.18)
	var data := PackedByteArray()
	data.resize(frames)
	for i in frames:
		var t := float(i) / SAMPLE_RATE
		var env := exp(-t / 0.045)
		var tone := sin(TAU * (95.0 - 280.0 * t) * t)
		var value := (tone * 0.7 + randf_range(-1.0, 1.0) * 0.3) * env
		data[i] = int(clampf(128.0 + value * 110.0, 0.0, 255.0))
	return _make_wav(data)


func _make_whoosh_stream() -> AudioStreamWAV:
	var frames := int(SAMPLE_RATE * 0.16)
	var data := PackedByteArray()
	data.resize(frames)
	var smoothed := 0.0
	for i in frames:
		var t := float(i) / SAMPLE_RATE
		var env := sin(PI * clampf(t / 0.16, 0.0, 1.0))
		smoothed = smoothed * 0.82 + randf_range(-1.0, 1.0) * 0.18
		data[i] = int(clampf(128.0 + smoothed * env * 95.0, 0.0, 255.0))
	return _make_wav(data)


func _make_shot_stream() -> AudioStreamWAV:
	var frames := int(SAMPLE_RATE * 0.24)
	var data := PackedByteArray()
	data.resize(frames)
	for i in frames:
		var t := float(i) / SAMPLE_RATE
		var env := exp(-t / 0.03)
		var value := randf_range(-1.0, 1.0) * env + sin(TAU * 120.0 * t) * env * 0.35
		data[i] = int(clampf(128.0 + value * 120.0, 0.0, 255.0))
	return _make_wav(data)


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


## Phase 21: sliders speak 0..1, the mixer speaks decibels.
func set_bus_volume_linear(bus_name: String, value: float) -> void:
	var clamped := clampf(value, 0.0, 1.0)
	if clamped <= 0.001:
		set_volume_db(bus_name, -80.0)
		return
	set_volume_db(bus_name, linear_to_db(clamped))


func bus_volume_linear(bus_name: String) -> float:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return 1.0
	if AudioServer.is_bus_mute(idx):
		return 0.0
	return clampf(db_to_linear(AudioServer.get_bus_volume_db(idx)), 0.0, 1.0)


## Push the three saved sliders into the mixer. Called when a game scene
## starts, so a settings change from last session is already in force.
func apply_saved_volumes() -> void:
	set_bus_volume_linear("Master", float(SaveSystem.get_setting("master_volume", 0.9)))
	set_bus_volume_linear("Music", float(SaveSystem.get_setting("music_volume", 0.65)))
	set_bus_volume_linear("SFX", float(SaveSystem.get_setting("sfx_volume", 0.9)))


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
