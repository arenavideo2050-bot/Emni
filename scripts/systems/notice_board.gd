class_name NoticeBoard
extends Interactable
## A historical notice board. Interacting opens an info panel in the HUD
## with a localized text (Phase 1 stand-in for the Historical Archive,
## which grows in Phase 2). Built procedurally by WorldBuilder.

signal info_requested(title: String, body: String)

@export var info_title_key: String = "notice_1952_title"
@export var info_body_key: String = "notice_1952_body"


func interact(_player: Node3D) -> void:
	info_requested.emit(tr(info_title_key), tr(info_body_key))
	MissionSystem.notify_interact("notice_board")
	AudioManager.play_sfx("res://assets/audio/sfx/page_turn.ogg")
