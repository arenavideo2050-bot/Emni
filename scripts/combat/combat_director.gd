class_name CombatDirector
extends Node3D
## CombatDirector — spawns and cleans up the enemies of a mission stage.
##
## Mission data only says *what* should happen:
##   { "type": "eliminate", "encounter_id": "1952_mastans",
##     "enemy_type": "mastan", "count": 3, "spawn_points": [[x,y,z], ...] }
## The director listens to MissionSystem.stage_changed, fills the scene
## with EnemyFighter nodes, reports alive counts to the HUD and drops
## everybody when the stage ends. "survive" stages get a fresh wave
## whenever the previous one is cleared, until the timer runs out.

signal encounter_changed(alive: int, total: int)

const ENEMY_SCENE: PackedScene = preload("res://scenes/combat/enemy_fighter.tscn")
const SURVIVE_WAVE_DELAY := 2.5

var _stage: Dictionary = {}
var _encounter_id: String = ""
var _spawned: Array = []
var _alive: int = 0
var _total: int = 0
var _respawn_timer: float = 0.0


func _ready() -> void:
	MissionSystem.stage_changed.connect(_on_stage_changed)
	MissionSystem.mission_completed.connect(_on_mission_completed)


func _on_stage_changed(stage: Dictionary) -> void:
	_clear_spawned()
	_stage = {}
	_encounter_id = ""
	_total = 0
	var stage_type := str(stage.get("type", ""))
	if stage_type != "eliminate" and stage_type != "survive":
		encounter_changed.emit(0, 0)
		return
	_stage = stage
	_encounter_id = str(stage.get("encounter_id", ""))
	if stage_type == "eliminate":
		_total = maxi(int(stage.get("count", 0)), 0)
	_spawn_wave()


func _spawn_wave() -> void:
	var points: Array = _stage.get("spawn_points", [])
	if points.is_empty():
		return
	var count := maxi(int(_stage.get("count", points.size())), 1)
	for i in count:
		var point: Variant = points[i % points.size()]
		if not (point is Array) or (point as Array).size() < 3:
			continue
		var raw := point as Array
		var pos := Vector3(float(raw[0]), float(raw[1]) + 0.6, float(raw[2]))
		pos.x += randf_range(-0.4, 0.4)
		pos.z += randf_range(-0.4, 0.4)
		_spawn_enemy(pos)
	_recount()


func _spawn_enemy(pos: Vector3) -> void:
	var enemy := ENEMY_SCENE.instantiate() as EnemyFighter
	if enemy == null:
		return
	enemy.enemy_type = str(_stage.get("enemy_type", "mastan"))
	enemy.encounter_id = _encounter_id
	enemy.position = pos
	add_child(enemy)
	enemy.defeated.connect(_on_enemy_defeated)
	_spawned.append(enemy)
	_alive += 1


func _on_enemy_defeated(enemy: EnemyFighter) -> void:
	_spawned.erase(enemy)
	_alive = maxi(_alive - 1, 0)
	encounter_changed.emit(_alive, _total)
	if _alive == 0 and str(_stage.get("type", "")) == "survive":
		_respawn_timer = SURVIVE_WAVE_DELAY


func _process(delta: float) -> void:
	if _stage.is_empty() or str(_stage.get("type", "")) != "survive":
		return
	if _respawn_timer > 0.0:
		_respawn_timer -= delta
		if _respawn_timer <= 0.0:
			_respawn_timer = 0.0
			_spawn_wave()


func _recount() -> void:
	_alive = 0
	for enemy in _spawned:
		if is_instance_valid(enemy) and not (enemy as EnemyFighter).is_dead:
			_alive += 1
	encounter_changed.emit(_alive, _total)


func _clear_spawned() -> void:
	for enemy in _spawned:
		if is_instance_valid(enemy):
			(enemy as Node).queue_free()
	_spawned.clear()
	_alive = 0
	_respawn_timer = 0.0


func _on_mission_completed(_mission_id: String) -> void:
	_clear_spawned()
	_stage = {}
	_encounter_id = ""
	_total = 0
	encounter_changed.emit(0, 0)
