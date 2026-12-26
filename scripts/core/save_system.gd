extends Node
## SaveSystem — local, single-file JSON save (user://savegame.json).
##
## No backend, no accounts: everything lives on the player's device.
## Stored data: settings, chapter/mission progress, collected documents,
## current chapter + player position, and play-time stats.
##
## The static helpers (default_save_data / parse_save_data) are pure so
## they can be unit-tested without an instance. See tests/run_tests.gd.

const SAVE_PATH := "user://savegame.json"
const SAVE_VERSION := 1


func _ready() -> void:
	# First autoload: load translations before any scene needs tr().
	TranslationLoader.load_all()
	data = load_data()


# ---------------------------------------------------------------------------
# Static helpers (pure, testable)
# ---------------------------------------------------------------------------

static func default_save_data() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"settings": {
			"master_volume_db": 0.0,
			"music_volume_db": 0.0,
			"sfx_volume_db": 0.0,
			"master_volume": 0.9,
			"music_volume": 0.65,
			"sfx_volume": 0.9,
			"locale": "bn",
			"quality": "auto",
		},
		"progress": {
			"unlocked_chapters": ["chapter_1952", "chapter_1969", "chapter_1970", "chapter_1971", "chapter_2024"],
			"completed_missions": [],
			"collected_documents": [],
			"current_chapter": "chapter_1952",
			"player_position": [0.0, 0.5, 8.0],
			"active_mission": null,
			"active_stage": 0,
			"current_character": "student_01",
			"money": 0,
			"kills": 0,
			"owned_vehicles": [],
		},
		"stats": {
			"play_time_seconds": 0,
		},
	}


static func parse_save_data(raw: Dictionary) -> Dictionary:
	# Deep-merge over defaults so missing/corrupt fields can never crash
	# the game when a future version adds new settings.
	var merged := default_save_data()
	_deep_merge(merged, raw)
	return merged


static func _deep_merge(base: Dictionary, overlay: Dictionary) -> void:
	for key in overlay.keys():
		if overlay[key] is Dictionary and base.get(key) is Dictionary:
			_deep_merge(base[key], overlay[key])
		else:
			base[key] = overlay[key]


# ---------------------------------------------------------------------------
# Instance API
# ---------------------------------------------------------------------------

var data: Dictionary = {}


func load_data() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return default_save_data()
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		push_warning("SaveSystem: could not open save file, starting fresh.")
		return default_save_data()
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("SaveSystem: corrupted save file, starting fresh.")
		return default_save_data()
	return parse_save_data(parsed)


func save_data() -> bool:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("SaveSystem: could not write save file.")
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	return true


func has_save_file() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


## Reset progress only (keeps the player's settings). Used by "New Game".
func reset_progress() -> void:
	var settings: Dictionary = data.get("settings", default_save_data()["settings"])
	var fresh := default_save_data()
	fresh["settings"] = settings
	data = fresh


# --- Settings ---------------------------------------------------------------

func get_setting(key: String, fallback: Variant) -> Variant:
	return data.get("settings", {}).get(key, fallback)


func set_setting(key: String, value: Variant) -> void:
	if not data.has("settings"):
		data["settings"] = {}
	data["settings"][key] = value


# --- Progress ----------------------------------------------------------------

func get_current_chapter() -> String:
	return str(data.get("progress", {}).get("current_chapter", "chapter_1952"))


func set_current_chapter(chapter_id: String) -> void:
	if not data.has("progress"):
		data["progress"] = {}
	data["progress"]["current_chapter"] = chapter_id


func get_player_position() -> Vector3:
	var raw: Array = data.get("progress", {}).get("player_position", [0.0, 0.5, 8.0])
	if raw.size() == 3:
		return Vector3(float(raw[0]), float(raw[1]), float(raw[2]))
	return Vector3(0.0, 0.5, 8.0)


func set_player_position(pos: Vector3) -> void:
	if not data.has("progress"):
		data["progress"] = {}
	data["progress"]["player_position"] = [pos.x, pos.y, pos.z]


func is_chapter_unlocked(chapter_id: String) -> bool:
	return data.get("progress", {}).get("unlocked_chapters", []).has(chapter_id)


func unlock_chapter(chapter_id: String) -> void:
	var list: Array = data.get("progress", {}).get("unlocked_chapters", [])
	if not list.has(chapter_id):
		list.append(chapter_id)
		data["progress"]["unlocked_chapters"] = list


func is_mission_complete(mission_id: String) -> bool:
	return data.get("progress", {}).get("completed_missions", []).has(mission_id)


func mark_mission_complete(mission_id: String) -> void:
	var list: Array = data.get("progress", {}).get("completed_missions", [])
	if not list.has(mission_id):
		list.append(mission_id)
		data["progress"]["completed_missions"] = list


func collect_document(document_id: String) -> void:
	var list: Array = data.get("progress", {}).get("collected_documents", [])
	if not list.has(document_id):
		list.append(document_id)
		data["progress"]["collected_documents"] = list


## Phase 21: the cars the player owns. A spec is a plain dictionary so it
## survives a save/load round trip unchanged:
##   {id, kind, color:[r,g,b], max_speed, health, upgrades:[...]}
func owned_vehicles() -> Array:
	var list: Variant = data.get("progress", {}).get("owned_vehicles", [])
	return list if list is Array else []


## Add or replace a car by id. Returns the spec that was stored.
func own_vehicle(spec: Dictionary) -> Dictionary:
	var id := str(spec.get("id", ""))
	if id == "":
		return {}
	var list: Array = owned_vehicles()
	var replaced := false
	for i in list.size():
		if str((list[i] as Dictionary).get("id", "")) == id:
			list[i] = spec
			replaced = true
			break
	if not replaced:
		list.append(spec)
	data["progress"]["owned_vehicles"] = list
	return spec


func has_owned_vehicle(id: String) -> bool:
	for spec in owned_vehicles():
		if str((spec as Dictionary).get("id", "")) == id:
			return true
	return false


func forget_vehicle(id: String) -> void:
	var kept: Array = []
	for spec in owned_vehicles():
		if str((spec as Dictionary).get("id", "")) != id:
			kept.append(spec)
	data["progress"]["owned_vehicles"] = kept


func has_document(document_id: String) -> bool:
	return data.get("progress", {}).get("collected_documents", []).has(document_id)


## Active mission as [mission_id, stage_index]; empty if none.
func get_active_mission() -> Array:
	var active: Variant = data.get("progress", {}).get("active_mission", null)
	if active == null or not (active is Array) or (active as Array).size() != 2:
		return []
	return active


func set_active_mission(mission_id: String, stage_index: int) -> void:
	if not data.has("progress"):
		data["progress"] = {}
	data["progress"]["active_mission"] = [mission_id, stage_index]
	data["progress"]["active_stage"] = stage_index
	save_data()


func clear_active_mission() -> void:
	if not data.has("progress"):
		data["progress"] = {}
	data["progress"]["active_mission"] = null
	data["progress"]["active_stage"] = 0
	save_data()


func get_current_character() -> String:
	return str(data.get("progress", {}).get("current_character", "student_01"))


func set_current_character(character_id: String) -> void:
	if not data.has("progress"):
		data["progress"] = {}
	data["progress"]["current_character"] = character_id
	save_data()


# --- Combat wallet / stats (Phase 7) -----------------------------------------

func get_money() -> int:
	return int(data.get("progress", {}).get("money", 0))


func set_money(amount: int) -> void:
	if not data.has("progress"):
		data["progress"] = {}
	data["progress"]["money"] = maxi(amount, 0)


func get_kills() -> int:
	return int(data.get("progress", {}).get("kills", 0))


func add_kill() -> void:
	if not data.has("progress"):
		data["progress"] = {}
	data["progress"]["kills"] = get_kills() + 1


func add_play_time(seconds: float) -> void:
	if not data.has("stats"):
		data["stats"] = {}
	data["stats"]["play_time_seconds"] = int(data["stats"].get("play_time_seconds", 0)) + int(seconds)
