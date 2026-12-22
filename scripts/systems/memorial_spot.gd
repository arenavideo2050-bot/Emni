extends Interactable
class_name MemorialSpot
## Memorial spot (Phase 2): stone plinth + plaque. Interacting shows
## the historical note and notifies the MissionSystem.

signal info_requested(title: String, body: String)

@export var info_title_key: String = "memorial_1952_title"
@export var info_body_key: String = "memorial_1952_body"


func _ready() -> void:
	super()
	_build_visuals()


func interact(_player: Node3D) -> void:
	info_requested.emit(tr(info_title_key), tr(info_body_key))
	MissionSystem.notify_interact("memorial_spot")
	AudioManager.play_sfx("res://assets/audio/sfx/page_turn.ogg")


func _build_visuals() -> void:
	# Plinth + top slab + plaque, facing +Z (toward the spawn plaza).
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.62, 0.62, 0.66)
	stone.roughness = 0.95
	var plinth := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(2.4, 1.0, 1.2)
	plinth.mesh = box
	plinth.position.y = 0.5
	plinth.material_override = stone
	add_child(plinth)
	var slab := MeshInstance3D.new()
	var slab_mesh := BoxMesh.new()
	slab_mesh.size = Vector3(2.7, 0.18, 1.5)
	slab.mesh = slab_mesh
	slab.position.y = 1.09
	slab.material_override = stone
	add_child(slab)
	var plaque := MeshInstance3D.new()
	var plaque_mesh := BoxMesh.new()
	plaque_mesh.size = Vector3(1.6, 0.8, 0.06)
	plaque.mesh = plaque_mesh
	plaque.position = Vector3(0, 0.55, 0.63)
	var plaque_mat := StandardMaterial3D.new()
	plaque_mat.albedo_color = Color(0.85, 0.7, 0.3)
	plaque_mat.metallic = 0.6
	plaque_mat.roughness = 0.35
	plaque.material_override = plaque_mat
	add_child(plaque)
