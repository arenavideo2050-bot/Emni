class_name ChopShop
extends Node3D
## ChopShop — the yard behind the garage that buys hot cars (Phase 17).
##
## Street traffic becomes "stolen" the moment you take the wheel, and this
## yard pays for it: drive or walk a hot vehicle into the yard, press E, and
## the car is broken up for parts. The patrol loses interest in a car that
## no longer exists, so the yard is also a last-resort escape.

const YARD_RADIUS := 6.5
const SELL_PRICES := {
	"car": 140,
	"rickshaw": 90,
	"bus": 180,
	"jeep": 220,
	"van": 160,
}

var interact_distance: float = 4.2


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("chop_shop")
	_build_model()


func set_chapter(chapter_id: String) -> void:
	if chapter_id == "chapter_1971":
		global_position = Vector3(-6.5, 0.0, 13.5)
	else:
		global_position = Vector3(-6.5, 0.0, 18.5)
	rotation.y = PI


func get_prompt() -> String:
	return tr("hud_prompt_chop")


## Price for a vehicle kind, so the tests can check the table without a car.
func price_for(kind: String) -> int:
	return int(SELL_PRICES.get(kind, 120))


func interact(player: Node3D) -> void:
	var vehicle := _hot_vehicle(player)
	if vehicle == null:
		_toast("hud_chop_no_car")
		return
	var payout := price_for(str(vehicle.get("vehicle_kind")))
	if player.has_method("is_driving") and bool(player.call("is_driving")) \
			and player.call("current_vehicle") == vehicle:
		if player.has_method("end_driving"):
			player.call("end_driving", global_position + Vector3(2.4, 0.6, 0.0))
	vehicle.queue_free()
	CombatSystem.add_money(payout)
	var pursuit := get_tree().get_first_node_in_group("pursuit")
	if pursuit != null and pursuit.has_method("clear"):
		pursuit.call("clear")
	_toast_amount("hud_chop_sold", payout)


## The nearest stolen vehicle parked or driven inside the yard.
func _hot_vehicle(player: Node3D) -> Node3D:
	var wheel: Variant = null
	if player.has_method("current_vehicle"):
		wheel = player.call("current_vehicle")
	var best: Node3D = null
	var best_dist := INF
	for node in get_tree().get_nodes_in_group("vehicle"):
		var vehicle := node as Node3D
		if vehicle == null or not is_instance_valid(vehicle):
			continue
		if not bool(vehicle.get("stolen")):
			continue
		var dist := global_position.distance_to(vehicle.global_position)
		if dist > YARD_RADIUS:
			continue
		# Always prefer the car the player actually drove in.
		if wheel != null and wheel == vehicle:
			return vehicle
		if dist < best_dist:
			best = vehicle
			best_dist = dist
	return best


func _toast(key: String) -> void:
	if is_inside_tree():
		get_tree().call_group("hud", "show_toast", tr(key))


func _toast_amount(key: String, amount: int) -> void:
	if is_inside_tree():
		get_tree().call_group("hud", "show_toast", tr(key) % amount)


# --- Model (primitives, like everything else) --------------------------------

func _build_model() -> void:
	_box(Vector3(5.0, 0.1, 5.0), Vector3(0.0, 0.05, 0.0), Color(0.3, 0.28, 0.26))
	# Three walls and a corrugated roof: open at the front so cars can roll in.
	_box(Vector3(5.0, 2.4, 0.2), Vector3(0.0, 1.2, -2.4), Color(0.36, 0.34, 0.3))
	for x in [-2.4, 2.4]:
		_box(Vector3(0.2, 2.4, 5.0), Vector3(x, 1.2, 0.0), Color(0.4, 0.37, 0.33))
	_box(Vector3(5.4, 0.16, 5.4), Vector3(0.0, 2.5, 0.0), Color(0.25, 0.24, 0.22))
	# A pile of stripped parts and a stack of tyres.
	_box(Vector3(1.4, 0.5, 1.0), Vector3(-1.4, 0.25, -1.6), Color(0.32, 0.3, 0.28))
	for i in 3:
		var tyre := MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = 0.28
		ring.outer_radius = 0.5
		tyre.mesh = ring
		tyre.rotation.x = PI * 0.5
		tyre.position = Vector3(1.5, 0.16 + i * 0.24, -1.6)
		tyre.material_override = CharacterRig.material(Color(0.12, 0.12, 0.13))
		add_child(tyre)
	var label := Label3D.new()
	label.text = tr("chop_sign")
	label.font_size = 64
	label.pixel_size = 0.005
	label.outline_size = 10
	label.modulate = Color(0.86, 0.82, 0.66)
	label.position = Vector3(0.0, 2.05, 2.46)
	add_child(label)


func _box(size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.position = pos
	node.material_override = CharacterRig.material(color)
	add_child(node)
	return node
