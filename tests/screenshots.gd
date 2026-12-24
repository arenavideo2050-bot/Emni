extends Node
## Renders the menu (bn) and the 1952 start view to PNG/JPG files.
## Needs a display (xvfb in CI):
##   godot --path . res://tests/screenshots.tscn


func _ready() -> void:
	SaveSystem.reset_progress()
	SaveSystem.set_setting("locale", "bn")
	var menu: Node = load("res://scenes/main/main_menu.tscn").instantiate()
	add_child(menu)
	await _shot("menu")
	menu.queue_free()
	var game: Node = load("res://scenes/main/game.tscn").instantiate()
	add_child(game)
	CutscenePlayer.skip()
	await _shot("game")
	await _drive_shot(game)
	await _combat_shot(game)
	get_tree().quit()


## Phase 8: sit the player in the parked car on the 1952 road so the
## car model, the driving camera and the km/h readout all appear.
func _drive_shot(game: Node) -> void:
	var parked: DriveableVehicle = null
	for node in get_tree().get_nodes_in_group("vehicle"):
		var vehicle := node as DriveableVehicle
		if vehicle != null and not vehicle.autopilot:
			parked = vehicle
			break
	if parked == null:
		return
	# Face south down the main road so the run ahead is clear.
	parked.global_position = Vector3(1.4, 0.35, 9.0)
	parked.rotation.y = PI
	game.player.global_position = parked.global_position + Vector3(1.6, 0.6, 0.0)
	await get_tree().create_timer(0.3).timeout
	parked.enter(game.player)
	parked.throttle_override = 0.4
	await get_tree().create_timer(1.4).timeout
	await _shot("drive")
	# Phase 9: call the patrol in and freeze it for the chase photo.
	game.pursuit.raise_heat(2)
	await get_tree().create_timer(3.4).timeout
	var chaser: DriveableVehicle = null
	for node in get_tree().get_nodes_in_group("pursuer"):
		if node is DriveableVehicle:
			chaser = node as DriveableVehicle
			break
	if chaser == null:
		# The director may still be counting down: spawn one for the photo.
		var scene: PackedScene = load("res://scenes/vehicles/pursuit_vehicle.tscn")
		if scene != null:
			chaser = scene.instantiate() as DriveableVehicle
			if chaser != null:
				game.pursuit.add_child(chaser)
	if chaser != null:
		# Pose the patrol straight down the camera's line of sight so it
		# is guaranteed to be in frame, facing the player.
		chaser.chase_target = null
		chaser.speed = 0.0
		chaser.rotation.y = parked.rotation.y + PI
		var camera := get_viewport().get_camera_3d()
		if camera != null:
			chaser.global_position = camera.global_position \
				- camera.global_transform.basis.z * 13.0
			chaser.global_position.y = parked.global_position.y + 0.1
	await _shot("chase")
	game.pursuit.clear()
	parked.throttle_override = 0.0
	parked.exit()


## Phase 7: pose a street fight so the combat HUD, enemy bars, radar
## blips and the punch animation are all visible in CI screenshots.
func _combat_shot(game: Node) -> void:
	game.combat_director._on_stage_changed({
		"type": "eliminate",
		"encounter_id": "screenshot_fight",
		"enemy_type": "mastan",
		"count": 3,
		"marker_position": [0.0, 0.0, 6.0],
		"spawn_points": [[-3.0, 0.0, 4.5], [3.0, 0.0, 4.5], [0.0, 0.0, 5.5]],
	})
	game.player.global_position = Vector3(0.0, 0.6, 9.0)
	game.player.get_node("Model").rotation.y = PI
	CombatSystem.add_armor(40.0)
	CombatSystem.add_money(150)
	CombatSystem.damage_player(28.0, Vector3(0.0, 0.0, 5.0))
	await get_tree().create_timer(1.2).timeout
	game.player.attack()
	await get_tree().create_timer(0.12).timeout
	await _shot("combat")


func _shot(file_name: String) -> void:
	await get_tree().create_timer(2.0).timeout
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.resize(576, 324)
	image.save_jpg("res://builds/%s.jpg" % file_name, 0.55)
