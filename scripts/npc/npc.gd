extends Interactable
class_name NPC
## NPC — a named, wandering character who can start a dialogue.
## Phase 1 ambient behaviour upgraded in Phase 2: dialogue support,
## facing the player while talking, per-character body colour.
## Models are primitives for now; Blender models arrive in Phase 3/5.

@export var npc_id: String = "npc_generic"
@export var display_name: String = "Villager"
@export var dialogue_id: String = ""
@export var walk_speed: float = 1.2
@export var wander_radius: float = 4.0
@export var body_color: Color = Color(0.55, 0.35, 0.2)

@onready var model: Node3D = $Model
@onready var name_label: Label3D = $NameLabel
@onready var body_mesh: MeshInstance3D = $Model/Body

var _home: Vector3 = Vector3.ZERO
var _target: Vector3 = Vector3.ZERO
var _wait_timer: float = 0.0
var _bob_time: float = 0.0
var _talking: bool = false
var _arm_pivots: Array = []


func _ready() -> void:
	super()
	_home = global_position
	name_label.text = display_name
	_apply_body_color()
	_arm_pivots = CharacterRig.build_arms(model)
	_pick_target()


func set_talking(talking: bool) -> void:
	_talking = talking


func interact(_player: Node3D) -> void:
	if dialogue_id != "" and not DialogueSystem.is_active:
		DialogueSystem.start_dialogue(dialogue_id, self)


func _process(delta: float) -> void:
	if _talking:
		_face_player(delta)
		CharacterRig.idle_bob(model, Time.get_ticks_msec() * 0.001)
		CharacterRig.animate_arms(_arm_pivots, 0.0, 0.0)
		return
	if _wait_timer > 0.0:
		_wait_timer -= delta
		CharacterRig.idle_bob(model, Time.get_ticks_msec() * 0.001)
		CharacterRig.animate_arms(_arm_pivots, 0.0, 0.0)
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
	CharacterRig.animate_arms(_arm_pivots, _bob_time, 1.0)


func _face_player(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var to: Vector3 = player.global_position - global_position
	to.y = 0.0
	if to.length() > 0.01:
		model.rotation.y = lerp_angle(model.rotation.y, atan2(to.x, to.z), 10.0 * delta)


func _pick_target() -> void:
	_target = _home + Vector3(
		randf_range(-wander_radius, wander_radius), 0.0,
		randf_range(-wander_radius, wander_radius)
	)
	_target.y = 0.0


func _apply_body_color() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = body_color
	mat.roughness = 0.8
	body_mesh.material_override = mat
