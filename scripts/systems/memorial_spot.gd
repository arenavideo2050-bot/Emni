extends Interactable
class_name MemorialSpot
## Memorial spot (Phase 2): stone plinth + plaque. Interacting shows
## the historical note and notifies the MissionSystem.

signal info_requested(title: String, body: String)
signal cutscene_requested(cutscene_id: String)

@export var info_title_key: String = "memorial_1952_title"
@export var info_body_key: String = "memorial_1952_body"


func _ready() -> void:
	super()
	_build_visuals()


func interact(_player: Node3D) -> void:
	var stage := MissionSystem.get_cutscene_stage("memorial_spot")
	if not stage.is_empty():
		cutscene_requested.emit(str(stage.get("cutscene_id", "")))
		return
	info_requested.emit(tr(info_title_key), tr(info_body_key))
	MissionSystem.notify_interact("memorial_spot")
	AudioManager.play_sfx("res://assets/audio/sfx/page_turn.ogg")


func _build_visuals() -> void:
	# Steps leading up to the plinth.
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.62, 0.62, 0.66)
	stone.roughness = 0.95
	for i in 3:
		var step := MeshInstance3D.new()
		var step_mesh := BoxMesh.new()
		step_mesh.size = Vector3(3.2 + i * 0.3, 0.16, 0.5)
		step.mesh = step_mesh
		step.position = Vector3(0, 0.08 + i * 0.16, 1.2 - i * 0.25)
		step.material_override = stone
		add_child(step)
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
	# Wreath leaning against the plinth (torus + ribbon).
	var wreath := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.32
	torus.outer_radius = 0.45
	wreath.mesh = torus
	wreath.position = Vector3(0.9, 0.45, 0.75)
	wreath.rotation.x = deg_to_rad(15.0)
	var wreath_mat := StandardMaterial3D.new()
	wreath_mat.albedo_color = Color(0.25, 0.45, 0.2)
	wreath_mat.roughness = 0.9
	wreath.material_override = wreath_mat
	add_child(wreath)
	# Flowers at the base.
	var flower_colors := [Color(0.9, 0.3, 0.35), Color(0.95, 0.8, 0.3), Color(0.9, 0.5, 0.7)]
	for i in 6:
		var flower := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.09
		sphere.height = 0.18
		flower.mesh = sphere
		flower.position = Vector3(-1.1 + i * 0.44, 0.2, 1.1)
		var flower_mat := StandardMaterial3D.new()
		flower_mat.albedo_color = flower_colors[i % flower_colors.size()]
		flower.material_override = flower_mat
		add_child(flower)
