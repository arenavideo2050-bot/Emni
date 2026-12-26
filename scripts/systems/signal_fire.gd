class_name SignalFire
extends Node3D
## SignalFire — the beacon on the far bank (Phase 20).
##
## A ring of stones and a stack of dry bamboo on the sand. Nothing happens
## until somebody lights it: then there is flame, smoke and a lamp of light
## that can be seen from the camp across the water.
##
## It is also the far bank's mission point, so it follows the same contract
## as `InfoPoint`: the second press, once the mission has moved on to its
## cutscene stage, plays the cutscene instead of lighting anything again.

signal cutscene_requested(cutscene_id: String)

const TARGET_ID := "signal_fire"

var interact_distance: float = 3.2

var _lit: bool = false
var _time: float = 0.0
var _flame: MeshInstance3D = null
var _light: OmniLight3D = null


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("signal_fire")
	_build_pit()


func get_prompt() -> String:
	return tr("hud_prompt_signal_off") if _lit else tr("hud_prompt_signal_light")


func is_lit() -> bool:
	return _lit


func interact(_player: Node3D) -> void:
	if _lit:
		var stage := MissionSystem.get_cutscene_stage(TARGET_ID)
		if not stage.is_empty():
			cutscene_requested.emit(str(stage.get("cutscene_id", "")))
			return
	light()
	MissionSystem.notify_interact(TARGET_ID)


## Light it. Public so a cutscene or a mission can do it without a player.
func light() -> void:
	if _lit:
		return
	_lit = true
	_toast("hud_signal_lit")
	AudioManager.play_impact(0.7)
	var flame := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.06
	mesh.bottom_radius = 0.55
	mesh.height = 1.5
	flame.mesh = mesh
	flame.position = Vector3(0.0, 0.95, 0.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.62, 0.22)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.55, 0.18)
	mat.emission_energy_multiplier = 2.4
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame.material_override = mat
	add_child(flame)
	_flame = flame
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.68, 0.35)
	light.light_energy = 4.0
	light.omni_range = 26.0
	light.position = Vector3(0.0, 1.4, 0.0)
	add_child(light)
	_light = light
	_smoke()


func _smoke() -> void:
	var smoke := CPUParticles3D.new()
	smoke.amount = 22
	smoke.lifetime = 3.0
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	smoke.emission_sphere_radius = 0.3
	smoke.direction = Vector3(0.0, 1.0, 0.0)
	smoke.spread = 12.0
	smoke.initial_velocity_min = 0.9
	smoke.initial_velocity_max = 2.0
	smoke.gravity = Vector3(0.15, 1.2, 0.0)
	smoke.scale_amount_min = 0.6
	smoke.scale_amount_max = 1.6
	var puff := SphereMesh.new()
	puff.radius = 0.45
	puff.height = 0.9
	var puff_mat := StandardMaterial3D.new()
	puff_mat.albedo_color = Color(0.22, 0.2, 0.19, 0.4)
	puff_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff.material = puff_mat
	smoke.mesh = puff
	smoke.position = Vector3(0.0, 1.6, 0.0)
	add_child(smoke)


func _process(delta: float) -> void:
	if not _lit:
		return
	_time += delta
	# A fire is never still: flicker the lamp and the flame together.
	var beat := sin(_time * 9.0) * 0.5 + sin(_time * 3.7) * 0.5
	if _light != null:
		_light.light_energy = 4.0 + beat * 0.8
	if _flame != null:
		_flame.scale = Vector3(1.0 + beat * 0.08, 1.0 + beat * 0.16, 1.0 + beat * 0.08)


func _toast(key: String) -> void:
	if is_inside_tree():
		get_tree().call_group("hud", "show_toast", tr(key))


# --- Model (primitives, like everything else) --------------------------------

func _build_pit() -> void:
	# Ring of stones, dry bamboo stacked in the middle, two forked stakes.
	for i in 9:
		var angle := TAU * float(i) / 9.0
		_part(Vector3(0.42, 0.34, 0.42),
			Vector3(cos(angle) * 1.05, 0.12, sin(angle) * 1.05), Color(0.42, 0.41, 0.39))
	for i in 5:
		var log_mesh := _part(Vector3(1.5, 0.14, 0.14),
			Vector3(0.0, 0.26 + i * 0.05, 0.0), Color(0.36, 0.28, 0.18))
		log_mesh.rotation.y = float(i) * 0.62
	for x in [-0.9, 0.9]:
		_part(Vector3(0.1, 1.1, 0.1), Vector3(x, 0.55, 0.0), Color(0.3, 0.24, 0.16))


func _part(size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.position = pos
	node.material_override = CharacterRig.material(color)
	add_child(node)
	return node
