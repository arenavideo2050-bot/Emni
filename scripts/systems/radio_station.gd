class_name RadioStation
extends Node
## RadioStation — the set in every car (Phase 21).
##
## Each chapter carries its own dial. Press **R** behind the wheel and the
## radio steps to the next station in the list; the title comes up as a toast
## and the track starts. For `MANUAL_TIME` seconds the dial wins over the
## heat-driven score in `game.gd`, then the score takes the wheel back.
##
## Stations are plain data: a name plus a file in assets/audio/music/. That
## keeps them testable without a single note playing.

const MANUAL_TIME := 40.0
const MUSIC_DIR := "res://assets/audio/music/"

const STATIONS := {
	"chapter_1952": [
		{"name": "Dhaka Morning", "track": "dhaka_morning"},
	],
	"chapter_1969": [
		{"name": "Dhaka Morning", "track": "dhaka_morning"},
		{"name": "Students' Hour", "track": "election_1970"},
	],
	"chapter_1970": [
		{"name": "Election Desk", "track": "election_1970"},
		{"name": "Dhaka Morning", "track": "dhaka_morning"},
	],
	"chapter_1971": [
		{"name": "Camp Radio", "track": "camp_1971"},
		{"name": "The Night Watch", "track": "chase_theme"},
	],
	"chapter_2024": [
		{"name": "City FM", "track": "city_2024"},
		{"name": "Dhaka Morning", "track": "dhaka_morning"},
	],
}

var _chapter: String = "chapter_1952"
var _index: int = 0
var _manual: float = 0.0


func set_chapter(chapter_id: String) -> void:
	_chapter = chapter_id
	_index = 0
	_manual = 0.0


func _process(delta: float) -> void:
	_manual = maxf(_manual - delta, 0.0)


## The dial for the chapter the player is in.
func stations() -> Array:
	var list: Variant = STATIONS.get(_chapter, STATIONS.get("chapter_1952", []))
	return list if list is Array else []


func station_count() -> int:
	return stations().size()


func current_index() -> int:
	var count := station_count()
	if count <= 0:
		return 0
	return clampi(_index, 0, count - 1)


func current_station() -> Dictionary:
	var list := stations()
	if list.is_empty():
		return {}
	return list[current_index()]


func current_track_path() -> String:
	var station := current_station()
	if station.is_empty():
		return ""
	return MUSIC_DIR + str(station.get("track", "")) + ".wav"


## True while the player's choice outranks the heat score.
func override_active() -> bool:
	return _manual > 0.0


## Step the dial. Returns the station name, or "" when there is nothing to
## play in this chapter.
func tune_next() -> String:
	var list := stations()
	if list.is_empty():
		return ""
	_index = (current_index() + 1) % list.size()
	_manual = MANUAL_TIME
	var station := current_station()
	var path := current_track_path()
	if ResourceLoader.exists(path):
		AudioManager.play_music(path)
	if is_inside_tree():
		get_tree().call_group("hud", "show_toast",
			tr("hud_radio_station") % str(station.get("name", "")))
	AudioManager.play_radio()
	return str(station.get("name", ""))


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("radio"):
		return
	if not _player_driving():
		return
	get_viewport().set_input_as_handled()
	tune_next()


func _player_driving() -> bool:
	if not is_inside_tree():
		return false
	for node in get_tree().get_nodes_in_group("player"):
		if node.has_method("is_driving"):
			return bool(node.call("is_driving"))
	return false
