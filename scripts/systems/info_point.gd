class_name InfoPoint
extends Interactable
## Generic historical info point (Phase 4): a labelled spot that
## shows an info panel and notifies the MissionSystem with its
## `target_id`. Used for the 1971 camp well, ration table and gate.

signal info_requested(title: String, body: String)

@export var target_id: String = ""
@export var info_title_key: String = ""
@export var info_body_key: String = ""


func interact(_player: Node3D) -> void:
	if info_title_key != "" and info_body_key != "":
		info_requested.emit(tr(info_title_key), tr(info_body_key))
	if target_id != "":
		MissionSystem.notify_interact(target_id)
