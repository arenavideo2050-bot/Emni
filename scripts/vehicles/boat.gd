class_name RowBoat
extends DriveableVehicle
## RowBoat — the 1971 country boat, a real vehicle on the water (Phase 19).
##
## The car code in DriveableVehicle is wheels-and-gravity: sit on the floor,
## roll forward, steer. A boat has none of that, so this subclass replaces
## the physics with the water version:
##
##   * no gravity, no floor — the hull sits at FLOAT_Y and bobs;
##   * throttle works straight through the inherited `_drive_by_player()`,
##     so WASD / the touch stick and E-to-leave behave exactly like a car;
##   * the hull cannot leave the river strip: gliding into a bank slows it
##     down instead of beaching it;
##   * getting out puts the player on the near bank or the far bank,
##     whichever end of the crossing they are closer to — never in the
##     water.
##
## The group "boat_1971" is kept, so the camp's cutscene and this boat are
## the same object.

const DRAG := 1.6
const FLOAT_Y := 0.16
const BOB_HEIGHT := 0.05
const BOB_PERIOD := 1.7
const RIVER_MIN := Vector2(-30.0, -39.4)
const RIVER_MAX := Vector2(30.0, -23.6)
const NEAR_BANK_DROP := Vector3(0.0, 0.6, -22.2)
const FAR_BANK_DROP := Vector3(0.0, 0.7, -40.6)
## Past this z the far bank is nearer than the camp.
const MID_RIVER_Z := -31.5

var _time: float = 0.0


func _ready() -> void:
	super()
	add_to_group("boat")
	add_to_group("boat_1971")
	vehicle_kind = "boat"
	max_speed = 6.2
	reverse_speed = 2.4
	acceleration = 2.6
	brake = 3.4
	steer_rate = 0.85
	max_health = 500.0
	health = max_health
	# A boat is a bigger thing to step into than a car.
	interact_distance = 3.4


func get_prompt() -> String:
	return tr("hud_prompt_boat")


## True when the player is at the oars — exposed for the tests.
func is_rowing() -> bool:
	return driver != null


## "near" or "far" — which bank the hull is closest to.
func bank() -> String:
	return "far" if global_position.z < MID_RIVER_Z else "near"


func _build_shape() -> void:
	var shape_node := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if shape_node == null:
		return
	var box := BoxShape3D.new()
	box.size = Vector3(2.4, 0.9, 4.6)
	shape_node.shape = box
	shape_node.position = Vector3(0.0, 0.45, 0.0)


func _physics_process(delta: float) -> void:
	_time += delta
	if driver != null:
		_drive_by_player(delta)
	else:
		speed = move_toward(speed, 0.0, DRAG * delta)
	var forward := global_transform.basis.z
	velocity = Vector3(forward.x * speed, 0.0, forward.z * speed)
	move_and_slide()
	_float_and_clamp(delta)
	if driver != null:
		_carry_driver()


## Keeps the hull in the river; a bank is a wall you rub along, not a ramp.
func _float_and_clamp(delta: float) -> void:
	var pos := global_position
	var wanted := pos
	wanted.x = clampf(pos.x, RIVER_MIN.x, RIVER_MAX.x)
	wanted.z = clampf(pos.z, RIVER_MIN.y, RIVER_MAX.y)
	if not wanted.is_equal_approx(pos):
		# Beaching: the hull loses most of its way.
		speed = lerpf(speed, 0.0, clampf(delta * 6.0, 0.0, 1.0))
		wanted.y = FLOAT_Y + sin(_time * TAU / BOB_PERIOD) * BOB_HEIGHT
		global_position = wanted
	else:
		global_position = Vector3(pos.x, FLOAT_Y + sin(_time * TAU / BOB_PERIOD) * BOB_HEIGHT, pos.z)


## Never leave the player in the water: step out onto the nearest bank.
func exit() -> void:
	if driver == null:
		return
	var player := driver
	driver = null
	speed = 0.0
	throttle_override = 0.0
	steer_override = 0.0
	var spot := FAR_BANK_DROP if bank() == "far" else NEAR_BANK_DROP
	player.call("end_driving", spot)
	driving_changed.emit(false)


# --- Model (primitives, like everything else) --------------------------------

func _build_model() -> void:
	var hull := _part(Vector3(2.6, 0.5, 4.2), Vector3(0.0, 0.25, 0.0), Color(0.36, 0.27, 0.18))
	hull.rotation.x = 0.0
	# Raised bow and stern planks.
	_part(Vector3(2.2, 0.32, 1.0), Vector3(0.0, 0.5, 1.7), Color(0.4, 0.3, 0.2))
	_part(Vector3(2.2, 0.32, 1.0), Vector3(0.0, 0.5, -1.7), Color(0.4, 0.3, 0.2))
	# Gunwales and the plank floor.
	for x in [-1.3, 1.3]:
		_part(Vector3(0.14, 0.22, 4.2), Vector3(x, 0.62, 0.0), Color(0.5, 0.4, 0.26))
	_part(Vector3(2.2, 0.08, 3.2), Vector3(0.0, 0.1, 0.0), Color(0.28, 0.2, 0.14))
	# Two thwarts and an oar resting across them.
	_part(Vector3(2.3, 0.1, 0.4), Vector3(0.0, 0.42, 0.5), Color(0.46, 0.36, 0.24))
	_part(Vector3(2.3, 0.1, 0.4), Vector3(0.0, 0.42, -0.8), Color(0.46, 0.36, 0.24))
	var oar := _part(Vector3(0.1, 0.1, 3.0), Vector3(0.4, 0.5, 0.0), Color(0.52, 0.42, 0.28))
	oar.rotation.y = 0.06
	# A lantern on the bow post, lit for the night crossing.
	var post := _cylinder(Vector3(0.0, 0.62, 1.9), 0.05, 0.9, Color(0.34, 0.26, 0.17))
	post.name = "LanternPost"
	var lamp := _part(Vector3(0.22, 0.28, 0.22), Vector3(0.0, 1.5, 1.9), Color(1.0, 0.86, 0.55))
	lamp.name = "Lantern"


func _part(size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.position = pos
	node.material_override = CharacterRig.material(color)
	add_child(node)
	return node


func _cylinder(pos: Vector3, radius: float, height: float, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	node.mesh = mesh
	node.position = pos + Vector3(0.0, height * 0.5, 0.0)
	node.material_override = CharacterRig.material(color)
	add_child(node)
	return node
