extends Node3D
class_name AmbientNPC
## Phase 1 ambient NPC: wanders slowly around a home point with a walk
## bob and a floating name label. No dialogue yet — the full NPC /
## Dialogue / Mission systems arrive in Phase 2 (see
## documentation/PHASE_1_PLAN.md). The character models are simple
## primitives for now; Blender models replace them in Phase 3/5.

@export var display_name: String = "Villager"
@export var walk_speed: float = 1.2
@export var wander_radius: float = 4.0

@onready var model: Node3D = $Model
@onready var name_label: Label3D = $NameLabel

var _home: Vector3 = Vector3.ZERO
var _target: Vector3 = Vector3.ZERO
var _wait_timer: float = 0.0
var _bob_time: float = 0.0


func _ready() -> void:
	_home = global_position
	name_label.text = display_name
	_pick_target()


func _process(delta: float) -> void:
	if _wait_timer > 0.0:
		_wait_timer -= delta
		model.position.y = move_toward(model.position.y, 0.0, delta * 4.0)
		return

	var to := _target - global_position
	to.y = 0.0
	if to.length() < 0.3:
		_wait_timer = randf_range(2.0, 5.0)
		_pick_target()
		return

	var dir := to.normalized()
	global_position += dir * walk_speed * delta
	model.rotation.y = lerp_angle(model.rotation.y, atan2(dir.x, dir.z), 8.0 * delta)
	_bob_time += delta * 8.0
	model.position.y = abs(sin(_bob_time)) * 0.05


func _pick_target() -> void:
	_target = _home + Vector3(
		randf_range(-wander_radius, wander_radius), 0.0,
		randf_range(-wander_radius, wander_radius)
	)
	_target.y = 0.0
