class_name PedestrianCrossing
extends Node3D
## PedestrianCrossing — a zebra crossing the traffic actually respects (Phase 26).
##
## Painted stripes across the road, a sign on either side, and one question
## that the cars ask every frame: `is_occupied()`. If the player (or anyone in
## the `pedestrian` / `npc` groups) is standing on the stripes, the traffic
## coming up to the crossing brakes — which is the whole point of the paint.

const RADIUS := 4.2
const STRIPE_COUNT := 6
const STRIPE_WIDTH := 0.55
const STRIPE_GAP := 0.85
const STRIPE_LENGTH := 3.4

var _paint: StandardMaterial3D


func _ready() -> void:
	add_to_group("pedestrian_crossing")
	_build_paint()
	_build_crossing()


## Somebody is on the stripes.
func is_occupied() -> bool:
	return occupant_count() > 0


## How many people the cars have to wait for.
func occupant_count() -> int:
	if not is_inside_tree():
		return 0
	var count := 0
	for group in ["player", "pedestrian", "npc"]:
		for node in get_tree().get_nodes_in_group(group):
			var body := node as Node3D
			if body == null or not is_instance_valid(body):
				continue
			var flat := body.global_position - global_position
			flat.y = 0.0
			if flat.length() <= RADIUS:
				count += 1
	return count


func _build_paint() -> void:
	_paint = StandardMaterial3D.new()
	_paint.albedo_color = Color(0.9, 0.9, 0.86)
	_paint.roughness = 0.85


## White stripes running with the traffic, poles and a sign at either end.
func _build_crossing() -> void:
	var start := -(float(STRIPE_COUNT) - 1.0) * (STRIPE_WIDTH + STRIPE_GAP) * 0.5
	for index in STRIPE_COUNT:
		var stripe := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(STRIPE_WIDTH, 0.03, STRIPE_LENGTH)
		stripe.mesh = mesh
		stripe.material_override = _paint
		stripe.position = Vector3(start + float(index) * (STRIPE_WIDTH + STRIPE_GAP),
			0.03, 0.0)
		add_child(stripe)
	for side in [-1.0, 1.0]:
		var pole := MeshInstance3D.new()
		var pole_mesh := BoxMesh.new()
		pole_mesh.size = Vector3(0.1, 2.2, 0.1)
		pole.mesh = pole_mesh
		pole.material_override = CharacterRig.material(Color(0.72, 0.72, 0.7))
		pole.position = Vector3(0.0, 1.1, side * (STRIPE_LENGTH * 0.5 + 0.6))
		add_child(pole)
		var sign_board := MeshInstance3D.new()
		var sign_mesh := BoxMesh.new()
		sign_mesh.size = Vector3(0.62, 0.62, 0.06)
		sign_board.mesh = sign_mesh
		sign_board.material_override = CharacterRig.material(Color(0.16, 0.32, 0.62))
		sign_board.position = Vector3(0.0, 2.0, side * (STRIPE_LENGTH * 0.5 + 0.6))
		add_child(sign_board)
