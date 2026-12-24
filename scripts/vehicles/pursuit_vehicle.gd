class_name PursuitVehicle
extends DriveableVehicle
## PursuitVehicle — the patrol jeep/car that comes after the player.
##
## Same body as a normal vehicle, plus a mounted rifle: it chases the
## player's body (which rides along inside their car), shoots the car
## when the player is driving and the person when they are on foot.
## Nobody can carjack it, and once it is wrecked it stops shooting.

signal fired_at_player

const FIRE_RANGE := 26.0
const FIRE_COOLDOWN := 1.9
const SHOT_DAMAGE := 6.0
const CONE_DOT := 0.35
const SIREN_RANGE := 55.0
const SIREN_INTERVAL := 1.5
const FLASH_INTERVAL := 0.28

var _fire_cooldown: float = 0.0
var _siren_timer: float = 0.0
var _flash_timer: float = 0.0
var _beacon_red: MeshInstance3D = null
var _beacon_blue: MeshInstance3D = null
var _radio_done: bool = false


func _ready() -> void:
	super._ready()
	# Chasers are not for hire.
	remove_from_group("interactable")
	interact_distance = 0.0
	_build_light_bar()


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if is_wrecked:
		return
	_update_beacons(delta)
	_fire_cooldown = maxf(_fire_cooldown - delta, 0.0)
	if _fire_cooldown <= 0.0:
		_try_fire()


## Red/blue bar on the roof, plus a siren when the player is in earshot.
func _update_beacons(delta: float) -> void:
	_flash_timer += delta
	var red_on := int(_flash_timer / FLASH_INTERVAL) % 2 == 0
	if _beacon_red != null:
		_beacon_red.visible = red_on
	if _beacon_blue != null:
		_beacon_blue.visible = not red_on
	var target := _aim_body()
	if target == null:
		return
	var distance := global_position.distance_to(target.global_position)
	if distance > SIREN_RANGE:
		return
	_siren_timer = maxf(_siren_timer - delta, 0.0)
	if _siren_timer <= 0.0:
		_siren_timer = SIREN_INTERVAL
		AudioManager.play_siren()
	if not _radio_done:
		_radio_done = true
		AudioManager.play_radio()


func _build_light_bar() -> void:
	var model := get_node_or_null("Model")
	if model == null:
		return
	_beacon_red = _make_beacon(model, Vector3(-0.34, 1.62, -0.68), Color(1.0, 0.16, 0.12))
	_beacon_blue = _make_beacon(model, Vector3(0.34, 1.62, -0.68), Color(0.25, 0.45, 1.0))


func _make_beacon(parent: Node3D, pos: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.32, 0.14, 0.24)
	node.mesh = mesh
	node.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.3
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	node.material_override = mat
	parent.add_child(node)
	return node


## The body the patrol shoots at: the player's car if they are driving.
func _aim_body() -> Node3D:
	for node in get_tree().get_nodes_in_group("player"):
		var body := node as Node3D
		if body == null:
			continue
		if body.has_method("current_vehicle"):
			var wheel: Variant = body.call("current_vehicle")
			if wheel is Node3D and is_instance_valid(wheel):
				return wheel as Node3D
		return body
	return null


func _try_fire() -> void:
	var target := _aim_body()
	if target == null:
		return
	var to := target.global_position - global_position
	to.y = 0.0
	var distance := to.length()
	if distance < 1.0 or distance > FIRE_RANGE:
		return
	if global_transform.basis.z.dot(to.normalized()) < CONE_DOT:
		return
	_fire_cooldown = FIRE_COOLDOWN
	_shoot(target, distance)


func _shoot(target: Node3D, distance: float) -> void:
	var from := global_position + Vector3(0.0, 1.35, 0.0)
	var to := target.global_position + Vector3(0.0, 1.1, 0.0)
	AudioManager.play_shot()
	_tracer(from, to)
	fired_at_player.emit()
	var chance := clampf(1.2 - distance / 24.0, 0.3, 1.0)
	if randf() > chance:
		return
	if target is DriveableVehicle:
		(target as DriveableVehicle).take_damage(SHOT_DAMAGE)
	else:
		CombatSystem.damage_player(SHOT_DAMAGE, global_position)


func _tracer(from: Vector3, to: Vector3) -> void:
	var length := from.distance_to(to)
	if length < 0.2:
		return
	var parent := get_parent()
	if parent == null:
		return
	var tracer := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.035, 0.035, length)
	tracer.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.86, 0.45, 0.9)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tracer.material_override = mat
	parent.add_child(tracer)
	tracer.global_position = (from + to) * 0.5
	tracer.look_at(to, Vector3.UP)
	get_tree().create_timer(0.07).timeout.connect(tracer.queue_free)
