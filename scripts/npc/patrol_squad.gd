class_name PatrolSquad
extends Node3D
## PatrolSquad — a foot patrol walking the camp perimeter (Phase 17).
##
## Three soldiers march a fixed loop outside the sandbags. They are not
## fighters: if they see you out in the open for a moment they raise one
## star and keep walking, so the perimeter is something you slip past, not
## something you shoot. They never stack heat, so a mission can go on.

const MEMBERS := 3
const STEP_SPEED := 1.9
const SPOT_RADIUS := 8.0
const SPOT_COOLDOWN := 20.0
const FORMATION_GAP := 1.1
const TURN_RATE := 3.2

var _enabled: bool = false
var _route: Array = []
var _index: int = 0
var _cooldown: float = 0.0
var _members: Array[Node3D] = []


func _ready() -> void:
	add_to_group("patrol_squad")
	_build_route()
	_build_members()


func set_chapter(chapter_id: String) -> void:
	_enabled = chapter_id == "chapter_1971"
	visible = _enabled
	set_process(_enabled)
	_index = 0
	_cooldown = 0.0
	if not _route.is_empty():
		var start: Vector3 = _route[0]
		global_position = start
		for i in _members.size():
			_members[i].global_position = start + _formation(i)


func is_on_duty() -> bool:
	return _enabled


func member_count() -> int:
	return _members.size()


func _process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	_march(delta)
	if _cooldown > 0.0:
		return
	var player := _player_body()
	if player == null:
		return
	if CutscenePlayer.is_playing or DialogueSystem.is_active:
		return
	if global_position.distance_to(player.global_position) > SPOT_RADIUS:
		return
	var pursuit := get_tree().get_first_node_in_group("pursuit")
	if pursuit == null or not pursuit.has_method("raise_heat"):
		return
	if int(pursuit.get("wanted_level")) >= 1:
		return
	pursuit.call("raise_heat", 1)
	_cooldown = SPOT_COOLDOWN
	get_tree().call_group("hud", "show_toast", tr("hud_patrol_spotted"))


## March the squad along the loop, members trailing in a column.
func _march(delta: float) -> void:
	if _route.is_empty():
		return
	var target: Vector3 = _route[_index]
	var to: Vector3 = target - global_position
	to.y = 0.0
	if to.length() <= 0.6:
		_index = (_index + 1) % _route.size()
		target = _route[_index]
		to = target - global_position
		to.y = 0.0
	if to.length() > 0.001:
		var step: Vector3 = to.normalized() * STEP_SPEED * delta
		if step.length() > to.length():
			step = to
		global_position += step
		rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), clampf(delta * TURN_RATE, 0.0, 1.0))
	for i in _members.size():
		var member := _members[i]
		if member == null or not is_instance_valid(member):
			continue
		member.global_position = member.global_position.lerp(
			global_position + _formation(i), clampf(delta * 6.0, 0.0, 1.0))


func _formation(index: int) -> Vector3:
	var back := -basis.z.normalized() * FORMATION_GAP * float(index + 1)
	return back + Vector3(0.0, 0.0, 0.0)


# --- Model (primitives, like everything else) --------------------------------

func _build_route() -> void:
	_route.append(Vector3(-24.0, 0.0, -24.0))
	_route.append(Vector3(24.0, 0.0, -24.0))
	_route.append(Vector3(24.0, 0.0, 24.0))
	_route.append(Vector3(-24.0, 0.0, 24.0))


func _build_members() -> void:
	for i in MEMBERS:
		var soldier := Node3D.new()
		soldier.name = "Soldier%d" % i
		soldier.add_to_group("patrol_member")
		add_child(soldier)
		var khaki := Color(0.34, 0.36, 0.24)
		_box(soldier, Vector3(0.44, 0.62, 0.26), Vector3(0.0, 1.2, 0.0), khaki)
		_box(soldier, Vector3(0.28, 0.62, 0.24), Vector3(-0.11, 0.5, 0.0), khaki.darkened(0.12))
		_box(soldier, Vector3(0.28, 0.62, 0.24), Vector3(0.11, 0.5, 0.0), khaki.darkened(0.12))
		_box(soldier, Vector3(0.3, 0.3, 0.3), Vector3(0.0, 1.66, 0.0), Color(0.62, 0.5, 0.4))
		var helmet := MeshInstance3D.new()
		var dome := SphereMesh.new()
		dome.radius = 0.21
		dome.height = 0.3
		helmet.mesh = dome
		helmet.position = Vector3(0.0, 1.86, 0.0)
		helmet.material_override = CharacterRig.material(khaki.darkened(0.25))
		soldier.add_child(helmet)
		# Rifle slung across the back.
		_box(soldier, Vector3(0.06, 0.06, 0.9), Vector3(0.2, 1.25, -0.1), Color(0.16, 0.14, 0.12))
		_members.append(soldier)
	if not _route.is_empty():
		var start: Vector3 = _route[0]
		global_position = start


func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.position = pos
	node.material_override = CharacterRig.material(color)
	parent.add_child(node)
	return node


func _player_body() -> Node3D:
	for node in get_tree().get_nodes_in_group("player"):
		var body := node as Node3D
		if body != null:
			return body
	return null
