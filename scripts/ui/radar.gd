class_name GameRadar
extends Control
## GameRadar — the small round minimap in the corner (Phase 7).
##
## North-up: world -Z is up on the dial. Red dots are hostile fighters,
## grey dots are people, the gold dot is the active objective and the
## arrow in the middle is the player facing. Drawn with canvas calls,
## so it costs nothing on phones.

const RADIUS := 62.0
const RANGE := 26.0  ## metres from the edge of the dial to the centre

var _timer: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(RADIUS * 2.0, RADIUS * 2.0)
	set_anchors_preset(Control.PRESET_TOP_RIGHT, false)
	offset_left = -RADIUS * 2.0 - 16.0
	offset_top = 78.0
	offset_right = -16.0
	offset_bottom = 78.0 + RADIUS * 2.0


func _process(delta: float) -> void:
	_timer += delta
	if _timer >= 0.1:
		_timer = 0.0
		queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	draw_circle(center, RADIUS, Color(0.03, 0.05, 0.04, 0.82))
	draw_arc(center, RADIUS, 0.0, TAU, 48, Color(1.0, 0.85, 0.4, 0.75), 2.0)
	draw_line(center + Vector2(-RADIUS, 0.0), center + Vector2(RADIUS, 0.0),
		Color(1.0, 1.0, 1.0, 0.08), 1.0)
	draw_line(center + Vector2(0.0, -RADIUS), center + Vector2(0.0, RADIUS),
		Color(1.0, 1.0, 1.0, 0.08), 1.0)

	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	var origin: Vector3 = player.global_position

	for node in get_tree().get_nodes_in_group("interactable"):
		var npc := node as NPC
		if npc == null:
			continue
		_dot(center, origin, npc.global_position, Color(0.85, 0.85, 0.8, 0.55), 2.0)

	for node in get_tree().get_nodes_in_group("enemy"):
		var enemy := node as EnemyFighter
		if enemy == null or enemy.is_dead:
			continue
		_dot(center, origin, enemy.global_position, Color(0.9, 0.22, 0.18), 3.2)

	for node in get_tree().get_nodes_in_group("mission_marker"):
		var marker := node as Node3D
		if marker != null and marker.visible:
			_dot(center, origin, marker.global_position, Color(1.0, 0.85, 0.3), 4.0)

	# Player arrow, pointing where the body faces.
	var yaw: float = player.rotation.y
	var model := player.get_node_or_null("Model")
	if model is Node3D:
		yaw = (model as Node3D).rotation.y
	var forward := Vector2(sin(yaw), cos(yaw))
	var side := Vector2(forward.y, -forward.x)
	var arrow := PackedVector2Array([
		center + forward * 7.0,
		center - forward * 4.0 + side * 4.5,
		center - forward * 4.0 - side * 4.5,
	])
	draw_colored_polygon(arrow, Color(1.0, 0.95, 0.75))


func _dot(center: Vector2, origin: Vector3, target: Vector3, color: Color, radius: float) -> void:
	var offset := Vector2(target.x - origin.x, target.z - origin.z)
	if offset.length() > RANGE:
		return
	draw_circle(center + offset * (RADIUS / RANGE), radius, color)
