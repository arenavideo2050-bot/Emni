class_name CharacterRig
## Procedural humanoid: legs, torso, arms, head with face and hair,
## dressed per outfit (lungi / pajama / trousers / sari), with a walk
## cycle. Replaces the old capsule placeholders until Blender models
## exist. The model faces +Z.

static var _materials: Dictionary = {}


static func material(color: Color) -> StandardMaterial3D:
	var key := color.to_html()
	if not _materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.9
		_materials[key] = mat
	return _materials[key]


static func _part(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	node.material_override = material(color)
	parent.add_child(node)
	return node


static func _capsule(radius: float, height: float) -> CapsuleMesh:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 10
	mesh.rings = 4
	return mesh


static func _cone(top: float, bottom: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 14
	mesh.rings = 1
	return mesh


static func _ball(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 14
	mesh.rings = 7
	return mesh


static func _pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = pos
	parent.add_child(node)
	return node


## outfit keys: style ("lungi"|"pajama"|"trousers"|"sari"), shirt,
## lower, skin, hair (Color), cap (Color, optional), beard (Color,
## optional), scale (float, optional). Returns the animated pivots.
static func build(model: Node3D, outfit: Dictionary) -> Dictionary:
	for child in model.get_children():
		model.remove_child(child)
		child.queue_free()
	var style := str(outfit.get("style", "pajama"))
	var shirt: Color = outfit.get("shirt", Color(0.9, 0.9, 0.85))
	var lower: Color = outfit.get("lower", Color(0.85, 0.82, 0.75))
	var skin: Color = outfit.get("skin", Color(0.62, 0.43, 0.3))
	var hair: Color = outfit.get("hair", Color(0.06, 0.045, 0.04))
	var body := _pivot(model, Vector3.ZERO)
	body.scale = Vector3.ONE * float(outfit.get("scale", 1.0))

	var legs: Array = []
	var leg_color := lower if style == "pajama" or style == "trousers" else skin
	for side in [-1.0, 1.0]:
		var hip := _pivot(body, Vector3(side * 0.11, 0.86, 0.0))
		_part(hip, _capsule(0.085, 0.82), Vector3(0, -0.40, 0), leg_color)
		_part(hip, _ball(0.09), Vector3(0, -0.80, 0.06), Color(0.2, 0.12, 0.08)).scale = Vector3(1.0, 0.6, 1.6)
		legs.append(hip)

	if style == "lungi":
		_part(body, _cone(0.2, 0.25, 0.68), Vector3(0, 0.58, 0), lower)
		_part(body, _cone(0.252, 0.256, 0.05), Vector3(0, 0.34, 0), lower.lightened(0.45))
	elif style == "sari":
		_part(body, _cone(0.19, 0.31, 0.92), Vector3(0, 0.52, 0), lower)
		_part(body, _cone(0.306, 0.316, 0.07), Vector3(0, 0.11, 0), lower.darkened(0.45))

	# Torso; a long panjabi / kurta skirt falls below the waist.
	_part(body, _cone(0.21, 0.19, 0.58), Vector3(0, 1.14, 0), shirt)
	_part(body, _ball(0.215), Vector3(0, 1.39, 0), shirt).scale = Vector3(1.08, 0.62, 0.85)
	if style == "pajama":
		_part(body, _cone(0.19, 0.235, 0.34), Vector3(0, 0.72, 0), shirt)
	if style == "sari":
		# Aanchal across the shoulder.
		var drape := _part(body, _cone(0.232, 0.232, 0.14), Vector3(0, 1.22, 0), lower)
		drape.rotation.z = deg_to_rad(38.0)

	var arms: Array = []
	for side in [-1.0, 1.0]:
		var shoulder := _pivot(body, Vector3(side * 0.27, 1.36, 0.0))
		shoulder.rotation.z = side * 0.09
		_part(shoulder, _capsule(0.066, 0.36), Vector3(0, -0.14, 0), shirt)
		_part(shoulder, _capsule(0.052, 0.34), Vector3(0, -0.40, 0), skin)
		_part(shoulder, _ball(0.058), Vector3(0, -0.57, 0), skin)
		arms.append(shoulder)

	var head := _pivot(body, Vector3(0, 1.62, 0))
	_part(body, _cone(0.065, 0.07, 0.1), Vector3(0, 1.48, 0), skin)
	_part(head, _ball(0.155), Vector3.ZERO, skin).scale = Vector3(0.95, 1.08, 0.95)
	_part(head, _ball(0.165), Vector3(0, 0.045, -0.025), hair)
	for side in [-1.0, 1.0]:
		_part(head, _ball(0.018), Vector3(side * 0.052, 0.0, 0.145), Color(0.05, 0.03, 0.02))
		_part(head, _capsule(0.008, 0.06), Vector3(side * 0.055, 0.038, 0.143), hair).rotation.z = PI * 0.5
	_part(head, _ball(0.024), Vector3(0, -0.035, 0.15), skin.darkened(0.08))
	_part(head, _capsule(0.009, 0.06), Vector3(0, -0.085, 0.14), Color(0.35, 0.16, 0.14)).rotation.z = PI * 0.5
	if style == "sari":
		_part(head, _ball(0.095), Vector3(0, -0.04, -0.17), hair)
	if outfit.has("cap"):
		_part(head, _cone(0.12, 0.15, 0.09), Vector3(0, 0.19, -0.01), outfit["cap"])
	if outfit.has("beard"):
		_part(head, _ball(0.09), Vector3(0, -0.12, 0.08), outfit["beard"]).scale = Vector3(1.1, 1.0, 0.75)

	return {"arms": arms, "legs": legs, "body": body}


## phase in radians; swing amplitude scales with `amount` (0 = idle).
static func animate(rig: Dictionary, phase: float, amount: float) -> void:
	if rig.is_empty():
		return
	var swing := sin(phase) * amount
	(rig["arms"][0] as Node3D).rotation.x = swing * 0.6
	(rig["arms"][1] as Node3D).rotation.x = -swing * 0.6
	(rig["legs"][0] as Node3D).rotation.x = -swing * 0.55
	(rig["legs"][1] as Node3D).rotation.x = swing * 0.55


## Gentle idle breathing bob; call with the idle time.
static func idle_bob(model: Node3D, time: float) -> void:
	model.position.y = sin(time * 2.0) * 0.008
