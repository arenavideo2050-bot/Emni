class_name Showroom
extends Node3D
## Showroom — the three machines you can actually get into (Phase 23).
##
## The street used to have cars, rickshaws and the odd jeep. Now three more
## bodies are parked on pads in every chapter and each one drives like its own
## machine: a **bike** (`KIND_STATS.bike`, 20 m/s and 55 health), a green
## **CNG** three-wheeler (9.5 m/s, tight turning) and a **truck** (11 m/s,
## 420 health, turns like a barge).
##
## It spawns them on `set_chapter()`, so the pads are always full, and they are
## in the `showroom_vehicle` group for the tests.

const VEHICLE_SCENE: PackedScene = preload("res://scenes/vehicles/vehicle.tscn")
const KINDS: Array[String] = ["bike", "cng", "truck"]
const PAD_ORIGIN := Vector3(19.0, 0.45, 11.0)
const PAD_SPACING := Vector3(0.0, 0.0, 3.4)

var _spawned: Array = []


func _ready() -> void:
	add_to_group("showroom")


func set_chapter(_chapter_id: String) -> void:
	clear()
	spawn_all()


func spawn_all() -> void:
	for i in KINDS.size():
		var vehicle := VEHICLE_SCENE.instantiate() as DriveableVehicle
		if vehicle == null:
			break
		vehicle.name = "Showroom_%s" % KINDS[i]
		vehicle.apply_kind(KINDS[i])
		add_child(vehicle)
		vehicle.position = PAD_ORIGIN + PAD_SPACING * float(i)
		vehicle.rotation.y = PI * 0.5
		vehicle.add_to_group("showroom_vehicle")
		_spawned.append(vehicle)


func clear() -> void:
	for node in _spawned:
		if is_instance_valid(node):
			(node as Node).queue_free()
	_spawned.clear()


## How many machines are on the pads — for the tests.
func vehicle_count() -> int:
	var total := 0
	for node in _spawned:
		if is_instance_valid(node) and not (node as Node).is_queued_for_deletion():
			total += 1
	return total


## The machine of a given kind, or null.
func vehicle_of_kind(kind: String) -> DriveableVehicle:
	for node in _spawned:
		var vehicle := node as DriveableVehicle
		if vehicle != null and is_instance_valid(vehicle) and vehicle.vehicle_kind == kind:
			return vehicle
	return null
