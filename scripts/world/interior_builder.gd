class_name InteriorBuilder
extends Node3D
## InteriorBuilder — rooms behind the doors (Phase 24).
##
## The street has always been outside. Now two buildings have an inside: a
## tea house and a shop. Pressing **E** at their door puts the player in a real
## room — floor, four walls, a ceiling, a counter, shelves and a lamp — built
## once, far away from the street grid (ORIGIN + 16 m per kind), so no chapter
## layout can ever collide with it.
##
## The exit door inside the room calls `exit_room()`, which puts the player
## back on the pavement exactly where they came in. Everything is primitives
## and static bodies, so cover, collisions and the camera all work normally.

const ORIGIN := Vector3(150.0, 0.0, 0.0)
const ROOM := Vector3(10.0, 3.4, 8.0)
const ROOM_SPACING := 16.0
## Where the player lands inside a room, relative to the room's floor.
const ENTRY := Vector3(0.0, 0.3, -2.4)
const KINDS := ["teahouse", "shop"]

var _player: Node3D = null
var _inside: bool = false
var _kind: String = ""
var _return_position: Vector3 = Vector3.ZERO
var _rooms: Dictionary = {}


func _ready() -> void:
	add_to_group("interior_builder")


func bind(player: Node3D) -> void:
	_player = player


func is_inside() -> bool:
	return _inside


func current_kind() -> String:
	return _kind


func return_position() -> Vector3:
	return _return_position


func room_count() -> int:
	return _rooms.size()


## Step through a door. Returns false when the kind is unknown.
func enter(player: Node3D, kind: String, return_position: Vector3) -> bool:
	if not KINDS.has(kind):
		return false
	if player == null:
		return false
	_player = player
	var room := _room_for(kind)
	if room == null:
		return false
	_return_position = return_position
	_kind = kind
	_inside = true
	player.global_position = room.global_position + ENTRY
	if player.has_method("set_input_locked"):
		player.call("set_input_locked", false)
	if is_inside_tree():
		get_tree().call_group("hud", "show_toast", tr("hud_interior_enter") % tr("place_" + kind))
		AudioManager.play_door()
	return true


## Back out to the pavement.
func exit_room(player: Node3D = null) -> void:
	if not _inside:
		return
	var body: Node3D = player if player != null else _player
	if body != null and is_instance_valid(body):
		body.global_position = _return_position
	_inside = false
	_kind = ""
	if is_inside_tree():
		get_tree().call_group("hud", "show_toast", tr("hud_interior_leave"))
		AudioManager.play_door()


func _room_for(kind: String) -> Node3D:
	if _rooms.has(kind) and is_instance_valid(_rooms[kind]):
		return _rooms[kind] as Node3D
	var index := KINDS.find(kind)
	var offset := ORIGIN + Vector3(ROOM_SPACING * float(index), 0.0, 0.0)
	var room := _build_room(kind, offset)
	_rooms[kind] = room
	return room


func _build_room(kind: String, at: Vector3) -> Node3D:
	var room := Node3D.new()
	room.name = "Room_%s" % kind
	room.position = at
	add_child(room)
	var half := ROOM * 0.5
	var wall_color := Color(0.52, 0.47, 0.4) if kind == "teahouse" else Color(0.46, 0.48, 0.52)
	_solid(room, Vector3(ROOM.x, 0.4, ROOM.z), Vector3(0.0, -0.2, 0.0), Color(0.36, 0.3, 0.24), "Floor")
	# Walls: two side walls, a back wall and the front wall with the doorway.
	_solid(room, Vector3(0.3, ROOM.y, ROOM.z), Vector3(-half.x, half.y, 0.0), wall_color, "WallW")
	_solid(room, Vector3(0.3, ROOM.y, ROOM.z), Vector3(half.x, half.y, 0.0), wall_color, "WallE")
	_solid(room, Vector3(ROOM.x, ROOM.y, 0.3), Vector3(0.0, half.y, -half.z), wall_color, "WallN")
	_solid(room, Vector3(1.6, ROOM.y, 0.3), Vector3(-half.x + 0.8, half.y, half.z),
		wall_color, "WallSLeft")
	_solid(room, Vector3(1.6, ROOM.y, 0.3), Vector3(half.x - 0.8, half.y, half.z),
		wall_color, "WallSRight")
	_solid(room, Vector3(ROOM.x - 3.2, 1.0, 0.3), Vector3(0.0, ROOM.y - 0.5, half.z),
		wall_color, "Lintel")
	# A ceiling, so the room reads as a room from the inside.
	_mesh(room, Vector3(ROOM.x, 0.2, ROOM.z), Vector3(0.0, ROOM.y, 0.0),
		Color(0.32, 0.31, 0.3), "Ceiling")
	# Furniture.
	_mesh(room, Vector3(4.4, 1.0, 0.9), Vector3(0.0, 0.5, -half.z + 0.9),
		Color(0.42, 0.3, 0.2), "Counter")
	for i in 3:
		_mesh(room, Vector3(2.2, 0.1, 0.5), Vector3(-half.x + 1.6, 1.1 + 0.5 * float(i),
			-half.z + 1.9), Color(0.55, 0.42, 0.28), "Shelf%d" % i)
	_mesh(room, Vector3(1.2, 0.7, 1.2), Vector3(half.x - 2.0, 0.35, half.z - 2.2),
		Color(0.4, 0.34, 0.26), "Table")
	var lamp := OmniLight3D.new()
	lamp.name = "Lamp"
	lamp.position = Vector3(0.0, ROOM.y - 0.4, 0.0)
	lamp.light_energy = 2.4
	lamp.omni_range = 12.0
	lamp.light_color = Color(1.0, 0.86, 0.62)
	room.add_child(lamp)
	_mesh(room, Vector3(0.3, 0.1, 0.3), Vector3(0.0, ROOM.y - 0.45, 0.0),
		Color(1.0, 0.95, 0.8), "Bulb")
	# The way out.
	var door := BuildingDoor.new()
	door.name = "ExitDoor"
	door.interior_kind = BuildingDoor.EXIT_KIND
	door.position = Vector3(0.0, 0.0, half.z - 0.35)
	room.add_child(door)
	return room


func _solid(room: Node3D, size: Vector3, at: Vector3, color: Color, node_name: String) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = at
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	room.add_child(body)
	_mesh(room, size, at, color, node_name + "Mesh")


func _mesh(room: Node3D, size: Vector3, at: Vector3, color: Color, node_name: String) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.position = at
	node.material_override = CharacterRig.material(color)
	room.add_child(node)
	return node
