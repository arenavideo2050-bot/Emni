class_name CharacterRig
## Shared procedural character animation helpers (Phase 5).
## Characters are primitive capsule models; arms are built as
## shoulder pivots with capsule children so they can swing while
## walking, and idle breathing is a gentle model bob.

static func build_arms(model: Node3D) -> Array:
	# Returns [left_shoulder, right_shoulder] pivots.
	var pivots: Array = []
	for side in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.position = Vector3(side * 0.48, 1.32, 0.0)
		model.add_child(pivot)
		var arm := MeshInstance3D.new()
		var capsule := CapsuleMesh.new()
		capsule.radius = 0.09
		capsule.height = 0.55
		arm.mesh = capsule
		arm.position = Vector3(0.0, -0.25, 0.0)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.35, 0.3, 0.28)
		mat.roughness = 0.85
		arm.material_override = mat
		pivot.add_child(arm)
		pivots.append(pivot)
	return pivots


## phase in radians; swing amplitude scales with `amount` (0 = idle).
static func animate_arms(pivots: Array, phase: float, amount: float) -> void:
	if pivots.size() < 2:
		return
	(pivots[0] as Node3D).rotation.x = sin(phase) * 0.7 * amount
	(pivots[1] as Node3D).rotation.x = sin(phase + PI) * 0.7 * amount


## Gentle idle breathing bob; call with the idle time.
static func idle_bob(model: Node3D, time: float) -> void:
	model.position.y = sin(time * 2.0) * 0.015
