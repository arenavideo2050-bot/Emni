class_name EnemyFighter
extends CharacterBody3D
## EnemyFighter — a hostile fighter that belongs to one mission encounter.
##
## Phase 7 "streets and struggle": enemies are spawned by CombatDirector
## from mission data (`type: "eliminate"` / `"survive"` stages). They
## wander in place, chase the player, wind up an attack and hit with
## either fists or a rifle. Damage, knockback and death all go through
## CombatSystem so the HUD and the mission counter stay in sync.
##
## Cheap on purpose: primitive CharacterRig body, one raycast for
## gunfire, no navmesh (the maps are small and flat).

signal defeated(enemy: EnemyFighter)

const GRAVITY := 18.0
const AGGRO_RADIUS := 26.0
const LEASH_RADIUS := 36.0
const DROP_CHANCE := 0.7
const WEAPON_PICKUP_SCENE: PackedScene = preload("res://scenes/combat/weapon_pickup.tscn")

@export var enemy_type: String = "mastan"
@export var encounter_id: String = ""

var max_health: float = 50.0
var health: float = 50.0
var is_dead: bool = false

var _preset: Dictionary = {}
var _player: Node3D = null
var _home: Vector3 = Vector3.ZERO
var _cooldown: float = 0.0
var _windup: float = 0.0
var _stagger: float = 0.0
var _walk_phase: float = 0.0
var _rig: Dictionary = {}
var _bar_root: Node3D = null
var _bar_fill: MeshInstance3D = null

@onready var model: Node3D = $Model
@onready var name_label: Label3D = $NameLabel
@onready var collision_shape: CollisionShape3D = $CollisionShape3D


## Every enemy archetype lives here: stats + outfit + display name key.
## Mission files only store the `enemy_type` string, so balance is
## changed in one place. tests/run_tests.gd checks these presets.
static func get_preset(kind: String) -> Dictionary:
	match kind:
		"mastan":
			return {
				"health": 45.0, "damage": 7.0, "speed": 3.2, "attack_range": 2.0,
				"attack_cooldown": 1.3, "windup": 0.3, "weapon": "fists", "money": 35,
				"name_key": "enemy_mastan",
				"outfit": {
					"style": "lungi", "shirt": Color(0.55, 0.25, 0.2),
					"lower": Color(0.3, 0.3, 0.28), "beard": Color(0.08, 0.06, 0.05),
				},
			}
		"razakar":
			return {
				"health": 60.0, "damage": 7.0, "speed": 3.4, "attack_range": 13.0,
				"attack_cooldown": 2.2, "windup": 0.45, "weapon": "rifle", "money": 70,
				"name_key": "enemy_razakar",
				"outfit": {
					"style": "trousers", "shirt": Color(0.36, 0.4, 0.29),
					"lower": Color(0.22, 0.24, 0.2), "cap": Color(0.22, 0.26, 0.2),
				},
			}
		"soldier":
			return {
				"health": 85.0, "damage": 10.0, "speed": 3.1, "attack_range": 15.0,
				"attack_cooldown": 2.4, "windup": 0.5, "weapon": "rifle", "money": 120,
				"name_key": "enemy_soldier",
				"outfit": {
					"style": "trousers", "shirt": Color(0.45, 0.44, 0.3),
					"lower": Color(0.28, 0.29, 0.22), "cap": Color(0.3, 0.32, 0.24),
				},
			}
		"commander":
			return {
				"health": 150.0, "damage": 16.0, "speed": 3.3, "attack_range": 16.0,
				"attack_cooldown": 1.6, "windup": 0.4, "weapon": "rifle", "money": 250,
				"name_key": "enemy_commander",
				"outfit": {
					"style": "trousers", "shirt": Color(0.2, 0.28, 0.2),
					"lower": Color(0.16, 0.18, 0.15), "cap": Color(0.14, 0.2, 0.14),
					"beard": Color(0.1, 0.08, 0.07),
				},
			}
	return {}


static func has_preset(kind: String) -> bool:
	return not get_preset(kind).is_empty()


func _ready() -> void:
	add_to_group("enemy")
	_home = global_position
	_preset = get_preset(enemy_type)
	if _preset.is_empty():
		_preset = get_preset("mastan")
	max_health = float(_preset.get("health", 50.0))
	health = max_health
	_player = get_tree().get_first_node_in_group("player")
	_build_model()
	_build_health_bar()
	if name_label != null:
		name_label.text = tr(str(_preset.get("name_key", "enemy_mastan")))
	_update_health_bar()


func _build_model() -> void:
	var outfit: Dictionary = _preset.get("outfit", {})
	_rig = CharacterRig.build(model, outfit)
	if str(_preset.get("weapon", "fists")) == "rifle":
		_add_rifle()


func _add_rifle() -> void:
	var arms: Array = _rig.get("arms", [])
	if arms.size() < 2:
		return
	var hand: Node3D = arms[1]
	var rifle := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.075, 0.075, 0.85)
	rifle.mesh = mesh
	rifle.material_override = CharacterRig.material(Color(0.18, 0.16, 0.14))
	rifle.position = Vector3(0.0, -0.58, 0.3)
	rifle.rotation.x = deg_to_rad(8.0)
	hand.add_child(rifle)
	var barrel := MeshInstance3D.new()
	var barrel_mesh := CylinderMesh.new()
	barrel_mesh.top_radius = 0.02
	barrel_mesh.bottom_radius = 0.02
	barrel_mesh.height = 0.32
	barrel.mesh = barrel_mesh
	barrel.material_override = CharacterRig.material(Color(0.1, 0.1, 0.1))
	barrel.rotation.x = PI * 0.5
	barrel.position = Vector3(0.0, 0.0, 0.44)
	rifle.add_child(barrel)


# --- Health bar (a tiny billboard quad, cheaper than a Control) --------------

func _build_health_bar() -> void:
	_bar_root = Node3D.new()
	_bar_root.position = Vector3(0.0, 2.15, 0.0)
	add_child(_bar_root)
	var back := MeshInstance3D.new()
	var back_quad := QuadMesh.new()
	back_quad.size = Vector2(0.92, 0.11)
	back.mesh = back_quad
	var back_mat := StandardMaterial3D.new()
	back_mat.albedo_color = Color(0.05, 0.05, 0.05, 0.7)
	back_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	back_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	back_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	back.material_override = back_mat
	_bar_root.add_child(back)
	_bar_fill = MeshInstance3D.new()
	var fill_quad := QuadMesh.new()
	fill_quad.size = Vector2(0.86, 0.07)
	_bar_fill.mesh = fill_quad
	var fill_mat := StandardMaterial3D.new()
	fill_mat.albedo_color = Color(0.82, 0.18, 0.14)
	fill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fill_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_bar_fill.material_override = fill_mat
	_bar_fill.position.z = 0.012
	_bar_root.add_child(_bar_fill)


func _update_health_bar() -> void:
	if _bar_fill == null:
		return
	var ratio: float = clampf(health / maxf(max_health, 0.001), 0.0, 1.0)
	_bar_fill.scale.x = maxf(ratio, 0.001)
	_bar_fill.position.x = -(1.0 - ratio) * 0.43


# --- AI ----------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = -1.0
	if is_dead:
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return
	_cooldown = maxf(_cooldown - delta, 0.0)
	_stagger = maxf(_stagger - delta, 0.0)

	if _player == null or not is_instance_valid(_player) or CombatSystem.is_dead:
		_idle(delta)
		move_and_slide()
		return

	var to: Vector3 = _player.global_position - global_position
	to.y = 0.0
	var distance: float = to.length()
	if distance > AGGRO_RADIUS or global_position.distance_to(_home) > LEASH_RADIUS:
		_idle(delta)
		move_and_slide()
		return

	_face(to, delta)

	if _stagger > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 22.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 22.0 * delta)
		move_and_slide()
		return

	if _windup > 0.0:
		_windup = maxf(_windup - delta, 0.0)
		velocity.x = move_toward(velocity.x, 0.0, 22.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 22.0 * delta)
		if _windup <= 0.0:
			_strike(distance)
		move_and_slide()
		return

	var reach := float(_preset.get("attack_range", 2.0))
	var weapon := str(_preset.get("weapon", "fists"))
	var preferred: float = reach * 0.78 if weapon == "rifle" else reach * 0.72
	if distance > preferred:
		var dir: Vector3 = to.normalized()
		var speed := float(_preset.get("speed", 3.2))
		velocity.x = dir.x * speed
		velocity.z = dir.z * speed
		_walk_phase += delta * 9.0
		model.position.y = absf(sin(_walk_phase)) * 0.05
		CharacterRig.animate(_rig, _walk_phase, 1.0)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 22.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 22.0 * delta)
		CharacterRig.animate(_rig, 0.0, 0.0)
		if _cooldown <= 0.0:
			_windup = float(_preset.get("windup", 0.35))
	move_and_slide()


func _idle(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
	CharacterRig.animate(_rig, 0.0, 0.0)
	CharacterRig.idle_bob(model, Time.get_ticks_msec() * 0.001)


func _face(to: Vector3, delta: float) -> void:
	if to.length() < 0.05:
		return
	model.rotation.y = lerp_angle(model.rotation.y, atan2(to.x, to.z), 10.0 * delta)


func _strike(distance: float) -> void:
	_cooldown = float(_preset.get("attack_cooldown", 1.4))
	var reach := float(_preset.get("attack_range", 2.0))
	if distance > reach + 0.6:
		return
	var damage := float(_preset.get("damage", 8.0))
	if str(_preset.get("weapon", "fists")) == "rifle":
		if _has_line_of_sight():
			_fire_tracer()
			AudioManager.play_shot()
			# Farther shots are less reliable, so a firefight can be closed.
			var hit_chance: float = clampf(1.15 - distance / 22.0, 0.35, 1.0)
			if randf() <= hit_chance:
				CombatSystem.damage_player(damage, global_position)
	else:
		AudioManager.play_impact(0.45)
		CombatSystem.damage_player(damage, global_position)


func _has_line_of_sight() -> bool:
	if _player == null:
		return false
	var space := get_world_3d().direct_space_state
	if space == null:
		return false
	var query := PhysicsRayQueryParameters3D.create(
		global_position + Vector3(0.0, 1.3, 0.0),
		_player.global_position + Vector3(0.0, 1.0, 0.0),
		1
	)
	return space.intersect_ray(query).is_empty()


func _fire_tracer() -> void:
	if _player == null:
		return
	var from := global_position + Vector3(0.0, 1.3, 0.0)
	var to := _player.global_position + Vector3(0.0, 1.1, 0.0)
	var length: float = from.distance_to(to)
	if length < 0.1:
		return
	var tracer := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.035, 0.035, length)
	tracer.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.88, 0.5, 0.9)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tracer.material_override = mat
	var parent := get_parent()
	if parent == null:
		return
	parent.add_child(tracer)
	tracer.global_position = (from + to) * 0.5
	tracer.look_at(to, Vector3.UP)
	# The timer owns the connection, so a freed tracer is unhooked safely.
	get_tree().create_timer(0.07).timeout.connect(tracer.queue_free)


## Rifle-armed enemies leave their weapon behind so the player can
## fight back at range (Phase 8). Fists-only mastans drop nothing.
func _drop_weapon() -> void:
	var kind := str(_preset.get("weapon", "fists"))
	if kind == "fists" or randf() > DROP_CHANCE:
		return
	var parent := get_parent()
	if parent == null:
		return
	var pickup := WEAPON_PICKUP_SCENE.instantiate()
	if pickup.has_method("configure"):
		pickup.call("configure", kind, 14 if kind == "rifle" else 22)
	parent.add_child(pickup)
	if pickup is Node3D:
		(pickup as Node3D).global_position = global_position


# --- Damage ---------------------------------------------------------------

func take_damage(amount: float, from_dir: Vector3 = Vector3.ZERO) -> void:
	if is_dead or amount <= 0.0:
		return
	health = maxf(health - amount, 0.0)
	_stagger = 0.3
	_windup = 0.0
	if from_dir.length() > 0.01:
		velocity += from_dir.normalized() * 3.5
	_update_health_bar()
	var tween := create_tween()
	tween.tween_property(model, "scale", Vector3.ONE, 0.18).from(Vector3(1.07, 0.93, 1.07))
	if health <= 0.0:
		die()


func die() -> void:
	if is_dead:
		return
	is_dead = true
	velocity = Vector3.ZERO
	if collision_shape != null:
		collision_shape.set_deferred("disabled", true)
	if name_label != null:
		name_label.visible = false
	if _bar_root != null:
		_bar_root.visible = false
	CombatSystem.register_enemy_defeated(encounter_id, int(_preset.get("money", 0)))
	defeated.emit(self)
	AudioManager.play_impact(1.0)
	_drop_weapon()
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(model, "rotation:x", -PI * 0.5, 0.5) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(model, "position:y", -0.45, 0.5)
	# Let the body settle, then remove it (no await: the node may be
	# cleared by CombatDirector while the timer runs).
	get_tree().create_timer(3.0).timeout.connect(queue_free)
