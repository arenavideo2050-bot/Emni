class_name InfoPoint
extends Interactable
## Generic historical info point (Phase 4): a labelled spot that
## shows an info panel and notifies the MissionSystem with its
## `target_id`. Used for the 1971 camp well, ration table and gate.

signal info_requested(title: String, body: String)
signal cutscene_requested(cutscene_id: String)

@export var target_id: String = ""
@export var info_title_key: String = ""
@export var info_body_key: String = ""


func interact(_player: Node3D) -> void:
	var stage := MissionSystem.get_cutscene_stage(target_id)
	if not stage.is_empty():
		cutscene_requested.emit(str(stage.get("cutscene_id", "")))
		return
	if info_title_key != "" and info_body_key != "":
		info_requested.emit(tr(info_title_key), tr(info_body_key))
	if target_id != "":
		MissionSystem.notify_interact(target_id)
