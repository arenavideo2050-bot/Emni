class_name OwnedGarage
extends Node3D
## OwnedGarage — the cars that are actually yours (Phase 21).
##
## Buying from the lot used to mean "a car appears, and it is gone with the
## next chapter". Now the lot parks the car here instead: `park()` writes a
## small spec into the save (`{id, kind, color, max_speed, health, upgrades}`),
## and `respawn()` rebuilds them on the garage apron every time a chapter
## loads, so the car you paid for is still yours after the crossing.
##
## The apron holds `MAX_BAYS` cars; `repair_price()` is what the spray booth
## would charge to put a damaged owned car back together.

const MAX_BAYS := 3
const BAY_ORIGIN := Vector3(-16.0, 0.0, 11.5)
const BAY_SPACING := Vector3(0.0, 0.0, -3.2)
const REPAIR_PER_POINT := 0.7

const VEHICLE_SCENE: PackedScene = preload("res://scenes/vehicles/vehicle.tscn")

var _spawned: Array = []


func _ready() -> void:
	add_to_group("owned_garage")


func set_chapter(chapter_id: String) -> void:
	# position, not global_position: the tests instantiate this script on its
	# own, and the global setter needs a tree.
	position = BAY_ORIGIN
	if chapter_id == "chapter_1971":
		position = BAY_ORIGIN + Vector3(0.0, 0.0, -2.0)
	rotation.y = 0.0
	respawn()


## Where bay `index` parks.
func bay_position(index: int) -> Vector3:
	return BAY_ORIGIN + BAY_SPACING * float(index)


## The spec for a live vehicle, ready to be stored.
static func spec_of(vehicle: DriveableVehicle, id: String) -> Dictionary:
	if vehicle == null:
		return {}
	return {
		"id": id,
		"kind": vehicle.vehicle_kind,
		"color": [vehicle.body_color.r, vehicle.body_color.g, vehicle.body_color.b],
		"max_speed": vehicle.max_speed,
		"health": vehicle.health,
		"upgrades": vehicle.upgrades.duplicate(),
	}


## Keep this car. Returns the stored id ("" when there is no room).
func park(vehicle: DriveableVehicle, requested_id: String = "") -> String:
	if vehicle == null:
		return ""
	var id := requested_id
	if id == "":
		id = "owned_%d" % (SaveSystem.owned_vehicles().size() + 1)
	if not SaveSystem.has_owned_vehicle(id) and SaveSystem.owned_vehicles().size() >= MAX_BAYS:
		return ""
	var spec := spec_of(vehicle, id)
	if spec.is_empty():
		return ""
	SaveSystem.own_vehicle(spec)
	return id


func forget(id: String) -> void:
	SaveSystem.forget_vehicle(id)
	respawn()


## Rebuild every owned car on its bay. Anything already standing there is
## cleared first, so calling this twice does not duplicate the fleet.
func respawn() -> void:
	for node in _spawned:
		if is_instance_valid(node):
			(node as Node).queue_free()
	_spawned.clear()
	if VEHICLE_SCENE == null:
		return
	var index := 0
	for spec in SaveSystem.owned_vehicles():
		if index >= MAX_BAYS:
			break
		var vehicle := VEHICLE_SCENE.instantiate() as DriveableVehicle
		if vehicle == null:
			break
		_apply_spec(vehicle, spec as Dictionary)
		vehicle.name = "Owned_%d" % index
		add_child(vehicle)
		vehicle.position = bay_position(index) - BAY_ORIGIN
		vehicle.add_to_group("owned_car")
		_spawned.append(vehicle)
		index += 1


func _apply_spec(vehicle: DriveableVehicle, spec: Dictionary) -> void:
	var kind := str(spec.get("kind", "car"))
	if kind != "":
		vehicle.vehicle_kind = kind
	var color: Variant = spec.get("color", [])
	if color is Array and (color as Array).size() >= 3:
		vehicle.body_color = Color(float(color[0]), float(color[1]), float(color[2]))
	var speed := float(spec.get("max_speed", 0.0))
	if speed > 0.0:
		vehicle.max_speed = speed
	var health := float(spec.get("health", 0.0))
	if health > 0.0:
		vehicle.health = minf(health, vehicle.max_health)
	var upgrades: Variant = spec.get("upgrades", [])
	if upgrades is Array:
		for entry in upgrades:
			vehicle.apply_upgrade(str(entry))


## How many cars are standing on the apron — for the tests and the HUD.
func parked_count() -> int:
	var total := 0
	for node in _spawned:
		if is_instance_valid(node) and not (node as Node).is_queued_for_deletion():
			total += 1
	return total


## What the spray booth would charge to fix this car.
static func repair_price(vehicle: DriveableVehicle) -> int:
	if vehicle == null:
		return 0
	var missing := maxf(vehicle.max_health - vehicle.health, 0.0)
	return int(ceil(missing * REPAIR_PER_POINT))
