class_name WeaponPickup
extends Node3D
## WeaponPickup — a dropped firearm lying on the street.
##
## Rifle-armed enemies drop one of these when they go down. Walk close
## and press E: PlayerCombat takes the weapon and its rounds into the
## shared ammo pool, and the pickup disappears. Implements the same
## duck-typed interaction contract as info points and vehicles.

const DESPAWN_SECONDS := 90.0

@export var weapon_kind: String = "pistol"
@export var rounds: int = 22
## Phase 25: a weapon placed in the world (a cache, not a drop) stays put.
@export var despawn: bool = true

var interact_distance: float = 2.4

var _spin: float = 0.0
var _timer: float = 0.0
## The root stays put (the dropper positions it); the pivot bobs and spins.
var _pivot: Node3D


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("weapon_pickup")
	_pivot = Node3D.new()
	_pivot.position.y = 0.42
	add_child(_pivot)
	_build_model()
	if despawn:
		get_tree().create_timer(DESPAWN_SECONDS).timeout.connect(queue_free)


## Called by the dropper right after instantiation, before _ready runs.
func configure(kind: String, ammo: int) -> void:
	weapon_kind = kind
	rounds = maxi(ammo, 1)


func get_prompt() -> String:
	return tr("hud_prompt_weapon") % tr("weapon_%s" % weapon_kind)


func interact(player: Node3D) -> void:
	var combat := _find_combat(player)
	if combat == null:
		return
	combat.call("equip", weapon_kind, rounds)
	AudioManager.play_pickup()
	queue_free()


func _find_combat(player: Node3D) -> Node:
	for child in player.get_children():
		if child.has_method("equip") and child.has_method("switch_to_fists"):
			return child
	return null


func _process(delta: float) -> void:
	_spin += delta * 1.8
	_timer += delta
	if _pivot == null:
		return
	_pivot.rotation.y = _spin
	_pivot.position.y = 0.42 + sin(_timer * 2.2) * 0.06


func _build_model() -> void:
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.16, 0.17, 0.19)
	metal.metallic = 0.7
	metal.roughness = 0.4
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.36, 0.23, 0.14)

	var long_gun := weapon_kind != "pistol"
	var body := MeshInstance3D.new()
	var body_mesh := BoxMesh.new()
	match weapon_kind:
		"pistol":
			body_mesh.size = Vector3(0.1, 0.12, 0.52)
		"shotgun":
			body_mesh.size = Vector3(0.11, 0.13, 0.86)
		_:
			body_mesh.size = Vector3(0.09, 0.11, 1.05)
	body.mesh = body_mesh
	body.material_override = metal
	_pivot.add_child(body)

	# A magazine for the automatic rifle, a pump under the shotgun.
	if weapon_kind == "auto_rifle":
		var mag := MeshInstance3D.new()
		var mag_mesh := BoxMesh.new()
		mag_mesh.size = Vector3(0.07, 0.26, 0.14)
		mag.mesh = mag_mesh
		mag.material_override = metal
		mag.position = Vector3(0.0, -0.16, 0.06)
		_pivot.add_child(mag)
	elif weapon_kind == "shotgun":
		var pump := MeshInstance3D.new()
		var pump_mesh := BoxMesh.new()
		pump_mesh.size = Vector3(0.1, 0.09, 0.26)
		pump.mesh = pump_mesh
		pump.material_override = wood
		pump.position = Vector3(0.0, -0.08, 0.28)
		_pivot.add_child(pump)

	var stock := MeshInstance3D.new()
	var stock_mesh := BoxMesh.new()
	stock_mesh.size = Vector3(0.09, 0.24, 0.14)
	stock.mesh = stock_mesh
	stock.material_override = wood
	stock.position = Vector3(0.0, -0.14, -0.12 if not long_gun else -0.42)
	_pivot.add_child(stock)

	var barrel := MeshInstance3D.new()
	var barrel_mesh := CylinderMesh.new()
	var bore: float = 0.055 if weapon_kind == "shotgun" else 0.035
	barrel_mesh.top_radius = bore
	barrel_mesh.bottom_radius = bore
	barrel_mesh.height = 0.26 if not long_gun else (0.44 if weapon_kind == "shotgun" else 0.4)
	barrel.mesh = barrel_mesh
	barrel.material_override = metal
	barrel.rotation.x = PI * 0.5
	barrel.position = Vector3(0.0, 0.03, 0.3 if not long_gun else 0.68)
	_pivot.add_child(barrel)

	# A soft ground glow so the drop reads from a distance.
	var glow := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.42
	disc.bottom_radius = 0.42
	disc.height = 0.02
	glow.mesh = disc
	disc.radial_segments = 16
	var glow_mat := StandardMaterial3D.new()
	glow_mat.albedo_color = Color(1.0, 0.86, 0.4, 0.35)
	glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.material_override = glow_mat
	glow.position = Vector3(0.0, -0.38, 0.0)
	add_child(glow)
