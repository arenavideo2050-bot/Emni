extends Node
## MissionSystem — chapter missions with staged objectives (Phase 2).
##
## Mission data (data/missions/*.json):
##   { mission_id, title_key, stages: [{objective_key, type, ...}],
##     reward_document?, next_mission? }
## Stage types:
##   "interact" — interact with a target id (e.g. "notice_board")
##   "talk"     — finish a dialogue whose effect matches
##   "reach"    — player comes within `radius` of `marker_position`
## Progress persists in SaveSystem (active_mission / active_stage).

signal objective_changed(title: String, objective: String)
signal stage_changed(stage: Dictionary)
signal mission_completed(mission_id: String)

const MISSIONS_DIR := "res://data/missions/"

var missions: Dictionary = {}
var chapter_order: Array = []
var active_mission_id: String = ""
var active_stage_index: int = 0


static func validate_mission_data(data: Dictionary) -> Array:
	var errors: Array = []
	if str(data.get("mission_id", "")) == "":
		errors.append("missing mission_id")
	if str(data.get("title_key", "")) == "":
		errors.append("missing title_key")
	var stages: Variant = data.get("stages")
	if not (stages is Array) or stages.is_empty():
		errors.append("mission has no stages")
		return errors
	for stage in stages:
		if not (stage is Dictionary):
			errors.append("stage is not a dictionary")
			continue
		var stage_type := str(stage.get("type", ""))
		if stage_type not in ["interact", "talk", "reach", "cutscene"]:
			errors.append("unknown stage type: " + stage_type)
		if str(stage.get("objective_key", "")) == "":
			errors.append("stage missing objective_key")
		if stage_type == "interact" and str(stage.get("target", "")) == "":
			errors.append("interact stage missing target")
		if stage_type == "talk" and str(stage.get("effect", "")) == "":
			errors.append("talk stage missing effect")
		if stage_type == "reach" and not (stage.get("marker_position") is Array):
			errors.append("reach stage missing marker_position")
		if stage_type == "cutscene":
			if str(stage.get("target", "")) == "":
				errors.append("cutscene stage missing target")
			if str(stage.get("cutscene_id", "")) == "":
				errors.append("cutscene stage missing cutscene_id")
	return errors


func load_chapter_missions(chapter_id: String) -> void:
	missions.clear()
	chapter_order.clear()
	var chapter: Dictionary = ChapterManager.load_chapter_data(chapter_id)
	for mission_id in chapter.get("missions", []):
		var path := MISSIONS_DIR + str(mission_id) + ".json"
		if not FileAccess.file_exists(path):
			push_warning("MissionSystem: mission file missing: %s" % path)
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if typeof(parsed) != TYPE_DICTIONARY or not validate_mission_data(parsed).is_empty():
			push_warning("MissionSystem: invalid mission data: %s" % path)
			continue
		missions[str(mission_id)] = parsed
		chapter_order.append(str(mission_id))


## Resume the saved mission/stage, otherwise start the first
## uncompleted mission of the chapter.
func start_or_resume() -> void:
	var saved: Array = SaveSystem.get_active_mission()
	if not saved.is_empty():
		var saved_id := str(saved[0])
		if missions.has(saved_id) and not SaveSystem.is_mission_complete(saved_id):
			_start_mission(saved_id, int(saved[1]))
			return
	for mission_id in chapter_order:
		if not SaveSystem.is_mission_complete(mission_id):
			_start_mission(mission_id, 0)
			return
	# All missions complete.
	active_mission_id = ""
	objective_changed.emit("", "")


func notify_interact(target_id: String) -> void:
	var stage := _active_stage()
	if stage.is_empty() or str(stage.get("type", "")) != "interact":
		return
	if str(stage.get("target", "")) == target_id:
		_advance_stage()


func notify_dialogue_effect(effect: String) -> void:
	var stage := _active_stage()
	if stage.is_empty() or str(stage.get("type", "")) != "talk":
		return
	if str(stage.get("effect", "")) == effect:
		_advance_stage()


## Returns the active cutscene stage for a target, or {} if the
## current stage is not a cutscene for that target.
func get_cutscene_stage(target_id: String) -> Dictionary:
	var stage := _active_stage()
	if stage.is_empty() or str(stage.get("type", "")) != "cutscene":
		return {}
	if str(stage.get("target", "")) != target_id:
		return {}
	return stage


func notify_cutscene_finished(cutscene_id: String) -> void:
	var stage := _active_stage()
	if stage.is_empty() or str(stage.get("type", "")) != "cutscene":
		return
	if str(stage.get("cutscene_id", "")) == cutscene_id:
		_advance_stage()


func _process(_delta: float) -> void:
	var stage := _active_stage()
	if stage.is_empty() or str(stage.get("type", "")) != "reach":
		return
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var marker_pos: Array = stage.get("marker_position", [])
	if marker_pos.size() != 3:
		return
	var radius := float(stage.get("radius", 3.0))
	if player.global_position.distance_to(Vector3(float(marker_pos[0]), 0.0, float(marker_pos[2]))) <= radius:
		_advance_stage()


func get_mission_title(mission_id: String) -> String:
	if missions.has(mission_id):
		return tr(str(missions[mission_id].get("title_key", mission_id)))
	return mission_id


func _active_stage() -> Dictionary:
	if active_mission_id == "" or not missions.has(active_mission_id):
		return {}
	var stages: Array = missions[active_mission_id].get("stages", [])
	if active_stage_index < 0 or active_stage_index >= stages.size():
		return {}
	return stages[active_stage_index]


func _start_mission(mission_id: String, stage_index: int) -> void:
	active_mission_id = mission_id
	active_stage_index = stage_index
	SaveSystem.set_active_mission(mission_id, stage_index)
	_activate_stage()


func _activate_stage() -> void:
	var stage := _active_stage()
	if stage.is_empty():
		return
	stage_changed.emit(stage)
	objective_changed.emit(
		tr(str(missions[active_mission_id].get("title_key", ""))),
		tr(str(stage.get("objective_key", "")))
	)


func _advance_stage() -> void:
	active_stage_index += 1
	if _active_stage().is_empty():
		_complete_mission()
	else:
		SaveSystem.set_active_mission(active_mission_id, active_stage_index)
		_activate_stage()


func _complete_mission() -> void:
	var mission: Dictionary = missions[active_mission_id]
	var finished_id := active_mission_id
	active_mission_id = ""
	active_stage_index = 0
	SaveSystem.mark_mission_complete(finished_id)
	SaveSystem.clear_active_mission()
	var reward := str(mission.get("reward_document", ""))
	if reward != "":
		SaveSystem.collect_document(reward)
	mission_completed.emit(finished_id)
	var next_id := str(mission.get("next_mission", ""))
	if next_id != "" and missions.has(next_id) and not SaveSystem.is_mission_complete(next_id):
		_start_mission(next_id, 0)
	else:
		objective_changed.emit("", "")
