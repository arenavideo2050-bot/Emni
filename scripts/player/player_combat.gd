class_name PlayerCombat
extends Node3D
## PlayerCombat — the player's melee fighting, as a child node of Player.
##
## Left click / F swings a three-hit combo (16 → 19 → 28 damage).
## Right click / Q raises a guard that cuts incoming damage to 30%.
## Damage taken goes through CombatSystem, so dying, the HUD bar and
## respawning all live in one place. Enemies are found in the "enemy"
## group with a short range + facing check — no physics query needed.

const ATTACK_RANGE := 2.35
const ATTACK_ARC_DOT := 0.25  ## ~75 degrees either side of the facing
const ATTACK_COOLDOWN := 0.42
const COMBO_WINDOW := 1.1
const COMBO_DAMAGE := [16.0, 19.0, 28.0]
const BLOCK_MULTIPLIER := 0.3
const LUNGE_SPEED := 1.6
const AIM_ASSIST_DOT := 0.965  ## about 15 degrees either side of the aim
## Phase 22: right mouse is the guard with fists and the sights with a gun.
const ADS_ASSIST_DOT := 0.995  ## ~5 degrees: aimed shots go where you look
const ADS_DAMAGE_BONUS := 1.35  ## aimed shots hit harder
const RECOIL_SHAKE := 0.22

## Phase 8: firearms. Mission enemies with rifles drop these.
const WEAPONS := {
	"fists": {"damage": 16.0, "cooldown": 0.42, "range": 2.35},
	"pistol": {"damage": 18.0, "cooldown": 0.38, "range": 30.0},
	"rifle": {"damage": 26.0, "cooldown": 0.55, "range": 42.0},
}

signal weapon_changed(kind: String, ammo: int)
signal shot_fired(kind: String)

var _player = null
var _arms: Array = []
var _cooldown: float = 0.0
var _combo: int = 0
var _combo_window: float = 0.0
var _swing: float = 0.0
var _blocking: bool = false
var _was_blocking: bool = false
var _aiming: bool = false
var weapon_kind: String = "fists"
var ammo: int = 0
## Phase 9: while driving, shots go where the car points.
var aim_source: Node3D = null


func _ready() -> void:
	_player = get_parent()
	add_to_group("player_combat")


## PlayerController rebuilds the model when the character changes, so
## it hands the fresh arm pivots over for the punch animation.
func attach_rig(rig: Dictionary) -> void:
	_arms = rig.get("arms", [])


func _process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	_combo_window = maxf(_combo_window - delta, 0.0)
	if _combo_window <= 0.0:
		_combo = 0
	_swing = maxf(_swing - delta * 3.4, 0.0)
	# With a gun the same button aims instead of guarding.
	_aiming = _is_block_held() and is_armed() and can_act()
	_blocking = _is_block_held() and can_act() and not is_armed()
	_animate_arms()
	if _is_attack_pressed() and can_act():
		attack()


func can_act() -> bool:
	if _player == null:
		return false
	var locked: bool = _player.input_locked
	# Driving locks walking, not shooting: the drive-by uses the same attack.
	if locked and _player.has_method("is_driving") and bool(_player.call("is_driving")):
		locked = false
	return not locked and not DialogueSystem.is_active \
		and not CutscenePlayer.is_playing and not CombatSystem.is_dead \
		and not UIManager.is_paused


func is_blocking() -> bool:
	return _blocking


## Sights up? The camera and the HUD both ask.
func is_aiming() -> bool:
	return _aiming


func is_armed() -> bool:
	return weapon_kind != "fists"


static func weapon_stats(kind: String) -> Dictionary:
	if WEAPONS.has(kind):
		return WEAPONS[kind]
	return WEAPONS["fists"]


## Pick up a dropped firearm. Pistols and rifles share the same ammo pool.
func equip(kind: String, rounds: int) -> void:
	if not WEAPONS.has(kind) or kind == "fists":
		return
	weapon_kind = kind
	ammo += maxi(rounds, 1)
	weapon_changed.emit(weapon_kind, ammo)


func set_aim_source(source: Node3D) -> void:
	aim_source = source


func switch_to_fists() -> void:
	weapon_kind = "fists"
	ammo = 0
	weapon_changed.emit(weapon_kind, ammo)


## Swing once. Returns false while on cooldown / locked out.
func attack() -> bool:
	if not can_act() or _cooldown > 0.0:
		return false
	if is_armed():
		return _fire()
	_combo = mini(_combo + 1, COMBO_DAMAGE.size())
	var damage: float = COMBO_DAMAGE[_combo - 1]
	_cooldown = ATTACK_COOLDOWN
	_combo_window = COMBO_WINDOW
	_swing = 1.0
	var forward := _forward()
	_player.velocity += forward * LUNGE_SPEED
	AudioManager.play_whoosh()
	if _strike(damage, forward) > 0:
		AudioManager.play_impact(1.0)
	return true


## One shot: aim-assist picks a hostile in a narrow cone with a clear
## line, so mouse players do not need a pixel-perfect reticle.
func _fire() -> bool:
	var stats := weapon_stats(weapon_kind)
	if ammo <= 0:
		switch_to_fists()
		return false
	ammo -= 1
	_cooldown = float(stats.get("cooldown", 0.5))
	_swing = 0.7
	var forward := _forward()
	var reach := float(stats.get("range", 30.0))
	var origin: Vector3 = _player.global_position + Vector3(0.0, 1.25, 0.0)
	var hit_point: Vector3 = origin + forward * minf(reach, 24.0)
	var damage := float(stats.get("damage", 20.0))
	var bonus := ADS_DAMAGE_BONUS if _aiming else 1.0
	var target := _best_target(reach, forward)
	if target != null:
		hit_point = target.global_position + Vector3(0.0, 1.2, 0.0)
		target.take_damage(damage * bonus, forward)
		AudioManager.play_impact(0.8)
		_report_hit(_aiming)
	else:
		# No fighter in the cone? Try the patrol car / any other vehicle.
		var ride := _best_vehicle_target(reach, forward)
		if ride != null:
			hit_point = ride.global_position + Vector3(0.0, 1.1, 0.0)
			if ride.has_method("take_damage"):
				ride.call("take_damage", damage, forward)
			AudioManager.play_impact(0.8)
	_spawn_tracer(origin, hit_point)
	_expose_from_cover()
	AudioManager.play_shot()
	_kick_camera(RECOIL_SHAKE * (0.4 if _aiming else 1.0))
	shot_fired.emit(weapon_kind)
	weapon_changed.emit(weapon_kind, ammo)
	if ammo <= 0:
		switch_to_fists()
	return true


func _cover_system() -> Node:
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group("cover_system")


## Firing from cover exposes the player for a moment.
func _expose_from_cover() -> void:
	var cover := _cover_system()
	if cover != null and cover.has_method("expose"):
		cover.call("expose")


## The HUD flashes a hit marker; the camera takes a small kick.
func _report_hit(aimed: bool) -> void:
	if is_inside_tree():
		get_tree().call_group("hud", "show_hitmarker", aimed)


func _kick_camera(amount: float) -> void:
	if not is_inside_tree():
		return
	for node in get_tree().get_nodes_in_group("camera"):
		if node.has_method("add_shake"):
			node.call("add_shake", amount)


func _assist_dot() -> float:
	return ADS_ASSIST_DOT if _aiming else AIM_ASSIST_DOT


func _best_target(reach: float, forward: Vector3) -> EnemyFighter:
	var best: EnemyFighter = null
	var best_score: float = 2.0
	for node in get_tree().get_nodes_in_group("enemy"):
		var enemy := node as EnemyFighter
		if enemy == null or enemy.is_dead or not is_instance_valid(enemy):
			continue
		var offset: Vector3 = enemy.global_position - _player.global_position
		offset.y = 0.0
		var distance := offset.length()
		if distance < 0.2 or distance > reach:
			continue
		var dot := forward.dot(offset.normalized())
		if dot < _assist_dot():
			continue
		if not _line_clear(enemy):
			continue
		var score := 1.0 - dot
		if score < best_score:
			best_score = score
			best = enemy
	return best


## The nearest drivable body (not the one we are sitting in) in the cone.
func _best_vehicle_target(reach: float, forward: Vector3) -> Node3D:
	var best: Node3D = null
	var best_score: float = 2.0
	for node in get_tree().get_nodes_in_group("vehicle"):
		var body := node as Node3D
		if body == null or body == aim_source or not is_instance_valid(body):
			continue
		if bool(body.get("is_wrecked")):
			continue
		var offset: Vector3 = body.global_position - _player.global_position
		offset.y = 0.0
		var distance := offset.length()
		if distance < 1.0 or distance > reach:
			continue
		var dot := forward.dot(offset.normalized())
		if dot < _assist_dot():
			continue
		var score := 1.0 - dot
		if score < best_score:
			best_score = score
			best = body
	return best


func _line_clear(enemy: EnemyFighter) -> bool:
	var space: PhysicsDirectSpaceState3D = _player.get_world_3d().direct_space_state
	if space == null:
		return true
	var query := PhysicsRayQueryParameters3D.create(
		_player.global_position + Vector3(0.0, 1.25, 0.0),
		enemy.global_position + Vector3(0.0, 1.2, 0.0),
		1
	)
	return space.intersect_ray(query).is_empty()


func _spawn_tracer(from: Vector3, to: Vector3) -> void:
	var host: Node = _player.get_parent()
	if host == null:
		return
	var length := from.distance_to(to)
	if length < 0.2:
		return
	var tracer := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.03, 0.03, length)
	tracer.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.92, 0.6, 0.85)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tracer.material_override = mat
	host.add_child(tracer)
	tracer.global_position = (from + to) * 0.5
	tracer.look_at(to, Vector3.UP)
	get_tree().create_timer(0.06).timeout.connect(tracer.queue_free)


func _strike(damage: float, forward: Vector3) -> int:
	var hits := 0
	for node in get_tree().get_nodes_in_group("enemy"):
		var enemy := node as EnemyFighter
		if enemy == null or enemy.is_dead or not is_instance_valid(enemy):
			continue
		var offset: Vector3 = enemy.global_position - _player.global_position
		offset.y = 0.0
		if offset.length() > ATTACK_RANGE:
			continue
		if offset.length() > 0.05 and forward.dot(offset.normalized()) < ATTACK_ARC_DOT:
			continue
		enemy.take_damage(damage, forward)
		hits += 1
	return hits


## CombatSystem asks this before applying damage: a raised guard facing
## the attacker makes the hit cost 30%.
func damage_multiplier(attacker_position: Vector3) -> float:
	# Phase 23: a wall beats a guard.
	var cover := _cover_system()
	if cover != null:
		var cover_multiplier := float(cover.call("damage_multiplier"))
		if cover_multiplier < 1.0:
			return cover_multiplier
	if not _blocking:
		return 1.0
	var to: Vector3 = attacker_position - _player.global_position
	to.y = 0.0
	if to.length() < 0.05:
		return BLOCK_MULTIPLIER
	return BLOCK_MULTIPLIER if _forward().dot(to.normalized()) > 0.15 else 1.0


func _forward() -> Vector3:
	# _player is untyped on purpose: PlayerController <-> PlayerCombat
	# would otherwise be a cyclic class reference.
	if aim_source != null and is_instance_valid(aim_source):
		var forward := aim_source.global_transform.basis.z
		forward.y = 0.0
		if forward.length() > 0.01:
			return forward.normalized()
	var yaw: float = _player.rotation.y
	var model: Node = _player.get_node_or_null("Model")
	if model is Node3D:
		yaw = (model as Node3D).rotation.y
	return Vector3(sin(yaw), 0.0, cos(yaw))


## Punch with the right arm, guard with both. Walking animation is left
## untouched unless a swing or a guard is actually happening.
func _animate_arms() -> void:
	if _arms.size() < 2:
		return
	var left := _arms[0] as Node3D
	var right := _arms[1] as Node3D
	if left == null or right == null:
		return
	if _swing > 0.01:
		var s: float = sin(_swing * PI)
		right.rotation.x = -1.9 * s
		left.rotation.x = -0.6 * s
	elif _blocking:
		right.rotation.x = -1.25
		left.rotation.x = -1.25
		left.rotation.z = 0.55
		right.rotation.z = -0.55
	elif _was_blocking:
		left.rotation.z = -0.09
		right.rotation.z = 0.09
	_was_blocking = _blocking


func _is_attack_pressed() -> bool:
	return Input.is_action_just_pressed("attack") or InputManager.consume_attack()


func _is_block_held() -> bool:
	return Input.is_action_pressed("block") or InputManager.block_held
