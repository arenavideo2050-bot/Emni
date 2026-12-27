class_name HeistSafe
extends Node3D
## HeistSafe — the box the last 2024 mission is about (Phase 24).
##
## A heavy green safe in the clock-tower yard. Press E: it takes `CRACK_TIME`
## seconds of work (the prompt counts down), then it is open, the mission
## stage is informed and the police are called — the escape that follows is
## the whole point of the heist.
##
## The cracking is a timer, not a minigame, so the headless bot can finish it
## by holding still for three seconds.

const TARGET_ID := "heist_safe"
const CRACK_TIME := 3.0

var interact_distance: float = 2.8

var _cracking: float = 0.0
var _open: bool = false
var _cracker: Node3D = null


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("heist_safe")
	_build_model()


func is_open() -> bool:
	return _open


func is_cracking() -> bool:
	return _cracking > 0.0


func progress() -> float:
	return clampf(1.0 - _cracking / CRACK_TIME, 0.0, 1.0)


func get_prompt() -> String:
	if _open:
		return tr("hud_prompt_safe_open")
	if is_cracking():
		return tr("hud_prompt_safe_cracking") % int(ceil(_cracking))
	return tr("hud_prompt_safe") % int(CRACK_TIME)


func interact(player: Node3D) -> void:
	if _open:
		# Already cracked (a reload, or a mission that asks again): the yard
		# is still the answer, so tell the mission and say nothing new.
		MissionSystem.notify_interact(TARGET_ID)
		return
	if is_cracking():
		return
	_cracker = player
	_cracking = CRACK_TIME
	AudioManager.play_pickup()
	if is_inside_tree():
		get_tree().call_group("hud", "show_toast", tr("hud_safe_started"))


func _process(delta: float) -> void:
	if _open or _cracking <= 0.0:
		return
	_cracking = maxf(_cracking - delta, 0.0)
	if _cracking > 0.0:
		return
	_open_safe()


func _open_safe() -> void:
	_open = true
	_cracking = 0.0
	MissionSystem.notify_interact(TARGET_ID)
	AudioManager.play_impact(1.0)
	if is_inside_tree():
		get_tree().call_group("hud", "show_toast", tr("hud_safe_open"))
		var pursuit := get_tree().get_first_node_in_group("pursuit")
		if pursuit != null and pursuit.has_method("raise_heat"):
			pursuit.call("raise_heat", 1)


# --- Model -------------------------------------------------------------------

func _build_model() -> void:
	_body(Vector3(1.3, 1.5, 1.1), Vector3(0.0, 0.75, 0.0), Color(0.24, 0.36, 0.28))
	_body(Vector3(1.4, 0.12, 1.2), Vector3(0.0, 1.55, 0.0), Color(0.18, 0.26, 0.2))
	_body(Vector3(0.2, 0.2, 0.1), Vector3(0.0, 1.0, 0.58), Color(0.86, 0.82, 0.5))
	_body(Vector3(0.7, 0.1, 0.1), Vector3(0.0, 0.9, 0.56), Color(0.86, 0.82, 0.5))
	for x: float in [-0.5, 0.5]:
		for z: float in [-0.4, 0.4]:
			_body(Vector3(0.12, 0.2, 0.12), Vector3(x, 0.1, z), Color(0.16, 0.17, 0.18))


func _body(size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.position = at
	node.material_override = CharacterRig.material(color)
	add_child(node)
	return node
