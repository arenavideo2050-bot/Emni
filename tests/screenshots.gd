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
	get_tree().quit()


func _shot(file_name: String) -> void:
	await get_tree().create_timer(2.0).timeout
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.resize(576, 324)
	image.save_jpg("res://builds/%s.jpg" % file_name, 0.55)
