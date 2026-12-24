class_name TrafficDirector
extends Node3D
## TrafficDirector — spawns the moving street traffic and one parked car.
##
## 1952 Dhaka gets two cars and a rickshaw on the main roads; the 1971
## camp gets two jeeps on the dirt track. Autopilot vehicles loop
## between waypoints and can be commandeered by walking up and pressing
## E, which is what makes the streets feel alive.

const VEHICLE_SCENE: PackedScene = preload("res://scenes/vehicles/vehicle.tscn")


## Called by Game once the chapter is live, so the spawn set always
## matches the streets the player is standing on.
func setup(chapter_id: String) -> void:
	for child in get_children():
		child.queue_free()
	if chapter_id == "chapter_1971":
		_spawn("jeep", [[0.9, 0.0, -16.0], [0.9, 0.0, 16.0]], Color(0.36, 0.39, 0.23), 8.0)
		_spawn("jeep", [[-0.9, 0.0, 16.0], [-0.9, 0.0, -16.0]], Color(0.3, 0.34, 0.2), 6.5)
		_spawn("jeep", [], Color(0.42, 0.44, 0.28), 0.0, Vector3(-7.0, 0.2, 13.0))
	else:
		_spawn("car", [[1.4, 0.0, -18.0], [1.4, 0.0, 14.0]], Color(0.32, 0.45, 0.62), 9.0)
		_spawn("car", [[-1.4, 0.0, 14.0], [-1.4, 0.0, -18.0]], Color(0.6, 0.28, 0.22), 7.0)
		_spawn("rickshaw", [[-13.0, 0.0, 3.4], [13.0, 0.0, 3.4]], Color(0.22, 0.36, 0.3), 4.5)
		# A parked car near the plaza, ready for a joyride.
		_spawn("car", [], Color(0.78, 0.72, 0.55), 0.0, Vector3(-6.5, 0.2, 12.0))


func _spawn(kind: String, route: Array, color: Color, top_speed: float,
		at: Vector3 = Vector3(9999.0, 9999.0, 9999.0)) -> void:
	var vehicle := VEHICLE_SCENE.instantiate() as DriveableVehicle
	if vehicle == null:
		return
	vehicle.vehicle_kind = kind
	vehicle.body_color = color
	vehicle.max_speed = top_speed if top_speed > 0.0 else 11.0
	vehicle.waypoints = route
	vehicle.autopilot = not route.is_empty()
	add_child(vehicle)
	if at.x < 9000.0:
		vehicle.global_position = at
	elif not route.is_empty():
		var first: Array = route[0]
		vehicle.global_position = Vector3(float(first[0]), 0.3, float(first[2]))
