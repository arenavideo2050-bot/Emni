extends Node3D
class_name WorldBuilder
## WorldBuilder — procedurally builds the Phase 1 "Dhaka 1952" test
## world from primitives: ground, paths, buildings, trees, lamps, a
## notice board and ambient NPCs. This keeps Phase 1 scenes tiny and
## lets the game be playable before Blender assets exist. Phase 3
## replaces this with real modelled assets (same node layout, same
## groups and signals).

signal info_requested(title: String, body: String)
signal cutscene_requested(cutscene_id: String)

const NPC_SCENE: PackedScene = preload("res://scenes/npc/npc.tscn")

const BRICK := Color(0.62, 0.42, 0.32)
const CREAM := Color(0.88, 0.82, 0.68)
const WHITE := Color(0.94, 0.93, 0.88)
const DARK_ROOF := Color(0.28, 0.24, 0.2)
const GRASS := Color(0.34, 0.52, 0.26)
const DIRT := Color(0.72, 0.62, 0.47)
const LEAF := Color(0.22, 0.45, 0.2)
const TRUNK := Color(0.4, 0.3, 0.2)


func _ready() -> void:
	# Phase 23: the weather wets the ground through this handle.
	add_to_group("world")
	# Autoloads are ready before the scene tree, so the chapter is
	# already known from the save.
	var chapter := SaveSystem.get_current_chapter()
	if chapter == "chapter_1971":
		_build_1971_world()
	elif chapter == "chapter_1969":
		_build_1969_world()
	elif chapter == "chapter_1970":
		_build_1970_world()
	elif chapter == "chapter_2024":
		_build_2024_world()
	else:
		_build_1952_world()
	_build_boundary()
	_bake_static()
	# Anything with its own script has to be added after the bake, or its
	# meshes are merged into the static scenery and freed.
	_post_build(chapter)


func _build_1952_world() -> void:
	_build_ground()
	_build_paths()
	_build_buildings()
	_build_trees()
	_build_lamps()
	_build_notice_board()
	_build_memorial()
	_build_rickshaw()
	_build_street()
	_build_university_gate()
	_build_tram()
	_build_market()
	_build_benches()
	_spawn_npcs()


## The city itself, shared by the chapters set in Dhaka (1952, 1969, 1970):
## grounds, roads, buildings, lamps, the notice board and the memorial.
func _build_dhaka_city() -> void:
	_build_ground()
	_build_paths()
	_build_buildings()
	_build_trees()
	_build_lamps()
	_build_notice_board()
	_build_memorial()
	_build_rickshaw()
	_build_street()
	_build_university_gate()
	_build_tram()
	_build_market()
	_build_benches()


## Phase 13: the 1969 mass uprising happens on the same Dhaka streets as
## 1952, seventeen years on — so the city is reused and dressed with the
## movement's placards and a new crowd.
func _build_1969_world() -> void:
	_build_dhaka_city()
	_build_1969_placards()
	_spawn_1969_npcs()


## Phase 14: 1970 is election day in the same city — posters, a polling
## station and a queue of voters instead of the movement's placards.
func _build_1970_world() -> void:
	_build_dhaka_city()
	_build_1970_posters()
	_build_1970_polling_station()
	_spawn_1970_npcs()


## Holders again, so the groups survive `_bake_static()`.
func _build_1970_posters() -> void:
	var font: FontFile = load("res://assets/fonts/NotoSansBengali.ttf") as FontFile
	for spot in [Vector3(-6.0, 0, 6.6), Vector3(4.4, 0, 7.4), Vector3(6.6, 0, 10.0)]:
		var poster := Node3D.new()
		poster.name = "Poster1970"
		poster.position = spot
		poster.rotation.y = deg_to_rad(-20.0)
		poster.add_to_group("poster_1970")
		add_child(poster)
		_add_cylinder(poster, 0.05, 0.05, 1.9, Vector3(0, 0.95, 0), TRUNK)
		_add_box(poster, Vector3(1.3, 0.8, 0.06), Vector3(0, 1.9, 0), Color(0.95, 0.94, 0.88), false)
		var label := Label3D.new()
		label.text = tr("poster_1970")
		label.font_size = 76
		label.pixel_size = 0.005
		label.outline_size = 10
		label.modulate = Color(0.16, 0.3, 0.22)
		if font != null:
			label.font = font
		label.position = Vector3(0, 1.9, 0.05)
		label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		poster.add_child(label)


func _build_1970_polling_station() -> void:
	var station := Node3D.new()
	station.name = "PollingStation1970"
	station.position = Vector3(4.2, 0.0, -2.0)
	station.add_to_group("polling_station")
	add_child(station)
	# Table, sealed box and the booth frame behind it.
	_add_box(station, Vector3(2.4, 0.12, 1.0), Vector3(0, 0.85, 0), Color(0.6, 0.47, 0.3), false)
	for x in [-1.05, 1.05]:
		for z in [-0.4, 0.4]:
			_add_cylinder(station, 0.05, 0.05, 0.85, Vector3(x, 0.42, z), Color(0.35, 0.28, 0.2))
	_add_box(station, Vector3(0.6, 0.5, 0.45), Vector3(-0.5, 1.16, 0), Color(0.42, 0.38, 0.3))
	_add_box(station, Vector3(0.62, 0.06, 0.47), Vector3(-0.5, 1.42, 0), Color(0.8, 0.76, 0.6))
	# Booth: three canvas panels and a top bar.
	for x in [-0.9, 0.0, 0.9]:
		_add_box(station, Vector3(0.06, 2.0, 0.06), Vector3(x, 1.0, -1.4), Color(0.5, 0.45, 0.36))
	_add_box(station, Vector3(2.0, 1.6, 0.05), Vector3(0, 1.0, -1.55), Color(0.76, 0.72, 0.62), false)
	_add_box(station, Vector3(2.0, 0.08, 0.4), Vector3(0, 2.0, -1.4), Color(0.55, 0.45, 0.3), false)


## Phase 16: 2024 is the same city grown tall — towers on the skyline, a
## metro viaduct over the cross road and a billboard on the corner.
func _build_2024_world() -> void:
	_build_dhaka_city()
	_build_2024_skyline()
	_build_2024_props()
	_spawn_2024_npcs()


func _build_2024_skyline() -> void:
	var towers := [
		{"pos": Vector3(-22, 0, -20), "size": Vector3(8, 26, 8), "color": Color(0.78, 0.8, 0.82)},
		{"pos": Vector3(22, 0, -22), "size": Vector3(9, 30, 9), "color": Color(0.7, 0.74, 0.78)},
		{"pos": Vector3(-24, 0, 8), "size": Vector3(7, 20, 7), "color": Color(0.83, 0.8, 0.74)},
		{"pos": Vector3(24, 0, 14), "size": Vector3(8, 24, 8), "color": Color(0.74, 0.78, 0.8)},
		{"pos": Vector3(0, 0, -26), "size": Vector3(10, 22, 8), "color": Color(0.8, 0.78, 0.72)},
		{"pos": Vector3(-14, 0, -26), "size": Vector3(7, 18, 7), "color": Color(0.76, 0.79, 0.81)},
		{"pos": Vector3(14, 0, 26), "size": Vector3(9, 20, 9), "color": Color(0.82, 0.8, 0.76)},
		{"pos": Vector3(-8, 0, 26), "size": Vector3(6, 16, 6), "color": Color(0.79, 0.77, 0.73)},
	]
	for tower in towers:
		var holder := Node3D.new()
		holder.name = "Tower2024"
		holder.position = tower["pos"]
		holder.add_to_group("skyline_2024")
		add_child(holder)
		var size: Vector3 = tower["size"]
		var color: Color = tower["color"]
		_add_box(holder, size, Vector3(0, size.y * 0.5, 0), color)
		# Glazing bands and a roof box.
		for i in 3:
			var height := size.y * (0.3 + i * 0.22)
			_add_box(holder, Vector3(size.x + 0.1, 0.9, size.z + 0.1),
				Vector3(0, height, 0), Color(0.45, 0.55, 0.62), false)
		_add_box(holder, Vector3(size.x * 0.5, 2.2, size.z * 0.5),
			Vector3(0, size.y + 1.1, 0), color.darkened(0.2), false)


func _build_2024_props() -> void:
	var font: FontFile = load("res://assets/fonts/NotoSansBengali.ttf") as FontFile
	# Billboard on the corner.
	var billboard := Node3D.new()
	billboard.name = "Billboard2024"
	billboard.position = Vector3(7.2, 0.0, 10.0)
	billboard.rotation.y = -PI * 0.25
	billboard.add_to_group("billboard_2024")
	add_child(billboard)
	for x in [-2.0, 2.0]:
		_add_cylinder(billboard, 0.12, 0.12, 5.2, Vector3(x, 2.6, 0), Color(0.45, 0.45, 0.47))
	_add_box(billboard, Vector3(5.4, 2.8, 0.2), Vector3(0, 5.6, 0), Color(0.16, 0.18, 0.22), false)
	_add_box(billboard, Vector3(5.0, 2.4, 0.06), Vector3(0, 5.6, 0.14), Color(0.95, 0.93, 0.85), false)
	var label := Label3D.new()
	label.text = tr("billboard_2024")
	label.font_size = 96
	label.pixel_size = 0.006
	label.outline_size = 10
	label.modulate = Color(0.12, 0.32, 0.34)
	if font != null:
		label.font = font
	label.position = Vector3(0, 5.6, 0.2)
	billboard.add_child(label)

	# Metro viaduct across the cross road.
	var metro := Node3D.new()
	metro.name = "Metro2024"
	metro.position = Vector3(0.0, 0.0, 8.5)
	metro.add_to_group("metro_2024")
	add_child(metro)
	for x in [-9.0, -3.0, 3.0, 9.0]:
		_add_cylinder(metro, 0.55, 0.7, 6.4, Vector3(x, 3.2, 0), Color(0.72, 0.72, 0.7))
	_add_box(metro, Vector3(24, 1.1, 2.6), Vector3(0, 7.0, 0), Color(0.8, 0.8, 0.78), false)
	_add_box(metro, Vector3(24, 0.3, 2.9), Vector3(0, 6.4, 0), Color(0.4, 0.55, 0.6), false)


func _spawn_2024_npcs() -> void:
	_spawn([
		{"npc_id": "npc_karim_2024", "name": "Karim — Rickshaw Puller", "name_bn": "করিম — রিকশাচালক", "pos": Vector3(-3.4, 0, 2), "radius": 1.5, "dialogue_id": "dialogue_2024_rickshaw",
			"outfit": {"style": "lungi", "shirt": Color(0.5, 0.62, 0.45), "lower": Color(0.24, 0.28, 0.34)}},
		{"npc_id": "npc_2024_shop", "name": "Shopkeeper", "name_bn": "দোকানদার", "pos": Vector3(5.4, 0, 1.4), "radius": 1.2, "dialogue_id": "",
			"outfit": {"style": "trousers", "shirt": Color(0.85, 0.78, 0.6), "lower": Color(0.28, 0.26, 0.24)}},
		{"npc_id": "npc_2024_student_1", "name": "Student", "name_bn": "ছাত্র", "pos": Vector3(1.8, 0, 3.4), "radius": 2.2, "dialogue_id": "",
			"outfit": {"style": "trousers", "shirt": Color(0.4, 0.55, 0.7), "lower": Color(0.2, 0.22, 0.28)}},
		{"npc_id": "npc_2024_student_2", "name": "Student", "name_bn": "ছাত্রী", "pos": Vector3(-2.2, 0, -1.6), "radius": 2.0, "dialogue_id": "",
			"outfit": {"style": "sari", "shirt": Color(0.62, 0.35, 0.4), "lower": Color(0.9, 0.86, 0.72), "scale": 0.95}},
		{"npc_id": "npc_2024_walker", "name": "Commuter", "name_bn": "যাত্রী", "pos": Vector3(0.0, 0, 12.0), "radius": 3.4, "dialogue_id": "",
			"outfit": {"style": "trousers", "shirt": Color(0.92, 0.9, 0.84), "lower": Color(0.22, 0.3, 0.3)}},
	])


func _spawn_1970_npcs() -> void:
	_spawn([
		{"npc_id": "npc_matiur", "name": "Matiur — Polling Agent", "name_bn": "মতিউর — প্রিসাইডিং এজেন্ট", "pos": Vector3(-3.4, 0, 2), "radius": 1.5, "dialogue_id": "dialogue_1970_agent",
			"outfit": {"style": "trousers", "shirt": Color(0.88, 0.87, 0.8), "lower": Color(0.28, 0.3, 0.36)}},
		{"npc_id": "npc_1970_teacher", "name": "Mrs. Haque — Teacher", "name_bn": "মিসেস হক — শিক্ষিকা", "pos": Vector3(-6.2, 0, -3.0), "radius": 1.6, "dialogue_id": "",
			"outfit": {"style": "sari", "shirt": Color(0.35, 0.2, 0.4), "lower": Color(0.9, 0.82, 0.62), "scale": 0.96}},
		{"npc_id": "npc_1970_voter_1", "name": "Voter", "name_bn": "ভোটার", "pos": Vector3(2.6, 0, -1.4), "radius": 1.2, "dialogue_id": "",
			"outfit": {"style": "lungi", "shirt": Color(0.55, 0.45, 0.3), "lower": Color(0.25, 0.3, 0.28)}},
		{"npc_id": "npc_1970_voter_2", "name": "Voter", "name_bn": "ভোটার", "pos": Vector3(5.6, 0, -1.2), "radius": 1.2, "dialogue_id": "",
			"outfit": {"style": "sari", "shirt": Color(0.3, 0.44, 0.46), "lower": Color(0.78, 0.34, 0.26), "scale": 0.95}},
		{"npc_id": "npc_1970_student", "name": "Student", "name_bn": "ছাত্র", "pos": Vector3(1.0, 0, 3.0), "radius": 2.2, "dialogue_id": "",
			"outfit": {"style": "pajama", "shirt": Color(0.93, 0.92, 0.88), "lower": Color(0.86, 0.85, 0.8)}},
	])


## Each placard is a plain Node3D holder so the group survives
## `_bake_static()`, which merges and frees the raw scenery meshes.
func _build_1969_placards() -> void:
	var font: FontFile = load("res://assets/fonts/NotoSansBengali.ttf") as FontFile
	for spot in [Vector3(-2.9, 0, -4.4), Vector3(2.9, 0, -4.4), Vector3(5.2, 0, 6.4)]:
		var placard := Node3D.new()
		placard.name = "Placard1969"
		placard.position = spot
		placard.add_to_group("placard_1969")
		add_child(placard)
		_add_cylinder(placard, 0.05, 0.05, 2.0, Vector3(0, 1.0, 0), TRUNK)
		_add_box(placard, Vector3(1.7, 0.9, 0.08), Vector3(0, 2.3, 0), Color(0.86, 0.82, 0.68), false)
		var label := Label3D.new()
		label.text = tr("placard_1969")
		label.font_size = 64
		label.pixel_size = 0.004
		label.outline_size = 10
		label.modulate = Color(0.55, 0.12, 0.1)
		if font != null:
			label.font = font
		label.position = Vector3(0, 2.3, 0.06)
		label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		placard.add_child(label)


func _spawn_1969_npcs() -> void:
	_spawn([
		{"npc_id": "npc_nasir", "name": "Nasir — Student Organiser", "name_bn": "নাসির — ছাত্র সংগঠক", "pos": Vector3(-3.4, 0, 2), "radius": 1.5, "dialogue_id": "dialogue_1969_organizer",
			"outfit": {"style": "trousers", "shirt": Color(0.9, 0.9, 0.86), "lower": Color(0.3, 0.32, 0.4)}},
		{"npc_id": "npc_1969_worker", "name": "Jalal — Mill Worker", "name_bn": "জালাল — মিল শ্রমিক", "pos": Vector3(4.6, 0, 1.6), "radius": 2.0, "dialogue_id": "",
			"outfit": {"style": "lungi", "shirt": Color(0.55, 0.4, 0.25), "lower": Color(0.25, 0.3, 0.28)}},
		{"npc_id": "npc_1969_teacher", "name": "Mrs. Haque — Teacher", "name_bn": "মিসেস হক — শিক্ষিকা", "pos": Vector3(-6.2, 0, -3.0), "radius": 1.6, "dialogue_id": "",
			"outfit": {"style": "sari", "shirt": Color(0.35, 0.2, 0.4), "lower": Color(0.9, 0.82, 0.62), "scale": 0.96}},
		{"npc_id": "npc_1969_student_1", "name": "Student", "name_bn": "ছাত্র", "pos": Vector3(1.8, 0, -6.4), "radius": 2.4, "dialogue_id": "",
			"outfit": {"style": "pajama", "shirt": Color(0.92, 0.91, 0.87), "lower": Color(0.85, 0.84, 0.8)}},
		{"npc_id": "npc_1969_student_2", "name": "Student", "name_bn": "ছাত্রী", "pos": Vector3(-1.9, 0, -7.2), "radius": 2.2, "dialogue_id": "",
			"outfit": {"style": "sari", "shirt": Color(0.28, 0.44, 0.5), "lower": Color(0.8, 0.3, 0.25), "scale": 0.94}},
	])


# --- Construction helpers ----------------------------------------------------

func _make_material(color: Color, _roughness: float = 0.9) -> StandardMaterial3D:
	return CharacterRig.material(color)


## Box at `pos` (centre). Optionally gives it a StaticBody3D.
func _add_box(parent: Node, size: Vector3, pos: Vector3, color: Color, collide: bool = true) -> Node3D:
	var holder := Node3D.new()
	holder.position = pos
	parent.add_child(holder)
	var mesh_instance := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	mesh_instance.mesh = box_mesh
	mesh_instance.material_override = _make_material(color)
	holder.add_child(mesh_instance)
	if collide:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = size
		shape.shape = box_shape
		body.add_child(shape)
		holder.add_child(body)
	return holder


func _add_cylinder(parent: Node, top_radius: float, bottom_radius: float, height: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = top_radius
	cylinder.bottom_radius = bottom_radius
	cylinder.height = height
	mesh_instance.mesh = cylinder
	mesh_instance.position = pos
	mesh_instance.material_override = _make_material(color)
	parent.add_child(mesh_instance)
	return mesh_instance


func _add_sphere(parent: Node, radius: float, pos: Vector3, color: Color, squash_y: float = 1.0) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	sphere.radial_segments = 20
	sphere.rings = 12
	mesh_instance.mesh = sphere
	mesh_instance.position = pos
	mesh_instance.scale.y = squash_y
	mesh_instance.material_override = _make_material(color)
	parent.add_child(mesh_instance)
	return mesh_instance


# --- World sections ------------------------------------------------------------

## The ground plane's material — shared with the baked mesh (Phase 23).
var ground_material: StandardMaterial3D = null


func _build_ground() -> void:
	_add_box(self, Vector3(64, 1, 64), Vector3(0, -0.5, 0), GRASS)
	_build_ground_body_texture(Color(0.30, 0.45, 0.20), Color(0.46, 0.56, 0.27), Vector2(64, 64), 0.004)


## Mottled earth/grass: one noise-textured plane just above the ground.
func _build_ground_body_texture(dark: Color, light: Color, size: Vector2, height: float) -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.02
	noise.fractal_octaves = 4
	var ramp := Gradient.new()
	ramp.set_color(0, dark)
	ramp.set_color(1, light)
	var texture := NoiseTexture2D.new()
	texture.width = 256
	texture.height = 256
	texture.seamless = true
	texture.noise = noise
	texture.color_ramp = ramp
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = texture
	mat.uv1_scale = Vector3(size.x / 16.0, size.y / 16.0, 1.0)
	mat.roughness = 1.0
	var plane := PlaneMesh.new()
	plane.size = size
	var mesh := MeshInstance3D.new()
	mesh.name = "GroundPlane"
	mesh.mesh = plane
	mesh.material_override = mat
	mesh.position.y = height
	add_child(mesh)
	# _bake_static() merges the plane away but keeps this material object,
	# so the weather can still wet the ground through it.
	ground_material = mat


func _build_paths() -> void:
	var brick_road := Color(0.55, 0.36, 0.27)
	_add_box(self, Vector3(4.6, 0.02, 40), Vector3(0, 0.02, -4), brick_road, false)
	_add_box(self, Vector3(34, 0.02, 3.6), Vector3(0, 0.022, 4), brick_road, false)
	_add_box(self, Vector3(7, 0.02, 7), Vector3(0, 0.024, 8), DIRT, false)
	# Brick joints and a pale stone kerb.
	for i in 40:
		_add_box(self, Vector3(4.6, 0.005, 0.05), Vector3(0, 0.034, -23.5 + i), brick_road.darkened(0.3), false)
	for x in [-2.45, 2.45]:
		_add_box(self, Vector3(0.3, 0.14, 40), Vector3(x, 0.05, -4), Color(0.78, 0.73, 0.62), false)


func _build_buildings() -> void:
	_build_university(Vector3(0, 0, -14))
	_make_building(Vector3(-17, 0, -6), Vector3(7, 4.5, 10), Color(0.86, 0.72, 0.46), "Market Building")
	_build_mosque(Vector3(15, 0, -8))
	_make_building(Vector3(13, 0, 10), Vector3(6, 3.5, 6), CREAM, "House")
	_make_building(Vector3(10, 0, 19), Vector3(6, 3.5, 6), BRICK, "House")
	_make_building(Vector3(-13, 0, 16), Vector3(6, 3.5, 6), Color(0.62, 0.72, 0.66), "House")
	_build_clock_tower(Vector3(-11, 0, 12))
	_build_skyline()


## Pointed-arch opening on a +Z facing wall: dark rectangle + round top.
func _add_arch(x: float, base_y: float, z: float, width: float, height: float, trim: Color) -> void:
	var dark := Color(0.13, 0.09, 0.08)
	_add_box(self, Vector3(width + 0.24, height, 0.08), Vector3(x, base_y + height * 0.5, z), trim, false)
	_add_box(self, Vector3(width, height, 0.12), Vector3(x, base_y + height * 0.5, z + 0.01), dark, false)
	for layer in [[width * 0.5 + 0.12, 0.08, trim, 0.0], [width * 0.5, 0.12, dark, 0.01]]:
		var disc := _add_cylinder(self, layer[0], layer[0], layer[1], Vector3(x, base_y + height, z + layer[3]), layer[2])
		disc.rotation.x = PI * 0.5


func _add_dome(pos: Vector3, radius: float, color: Color) -> void:
	_add_cylinder(self, radius * 1.05, radius * 1.05, radius * 0.6, pos + Vector3(0, radius * 0.3, 0), CREAM)
	_add_sphere(self, radius, pos + Vector3(0, radius * 0.65, 0), color, 1.15)
	_add_cylinder(self, 0.02, 0.08, radius * 0.9, pos + Vector3(0, radius * 2.1, 0), Color(0.85, 0.68, 0.25))


## Curzon Hall inspired red-brick hall with a walk-through archway.
func _build_university(pos: Vector3) -> void:
	var red := Color(0.64, 0.23, 0.17)
	var front := pos.z + 3.0
	for side in [-1.0, 1.0]:
		var cx: float = side * 5.5
		_add_box(self, Vector3(6.6, 6.4, 6.0), Vector3(cx, 3.2, pos.z), red)
		_add_box(self, Vector3(6.9, 0.25, 6.3), Vector3(cx, 3.35, pos.z), CREAM, false)
		_add_box(self, Vector3(6.9, 0.45, 6.3), Vector3(cx, 6.6, pos.z), CREAM, false)
		for i in 3:
			var x: float = cx - 2.0 + i * 2.0
			_add_arch(x, 0.5, front + 0.06, 1.15, 1.7, CREAM)
			_add_arch(x, 3.9, front + 0.06, 1.0, 1.4, CREAM)
		for i in 7:
			_add_box(self, Vector3(0.35, 0.5, 0.35), Vector3(cx - 3.0 + i, 7.05, front - 0.15), red, false)
		# Corner turrets with chhatri domes.
		_add_cylinder(self, 0.55, 0.62, 8.0, Vector3(side * 8.8, 4.0, front), red.darkened(0.1))
		_add_dome(Vector3(side * 8.8, 8.0, front), 0.75, Color(0.9, 0.86, 0.76))
	# Central bay above the passage.
	_add_box(self, Vector3(4.4, 3.6, 6.2), Vector3(0, 5.9, pos.z), red)
	_add_box(self, Vector3(4.8, 0.4, 6.6), Vector3(0, 7.9, pos.z), CREAM, false)
	for x in [-1.3, 0.0, 1.3]:
		_add_arch(x, 4.9, front + 0.16, 0.8, 1.5, CREAM)
	for side in [-1.0, 1.0]:
		_add_box(self, Vector3(0.3, 4.1, 0.3), Vector3(side * 2.25, 2.05, front + 0.15), CREAM, false)
	_add_dome(Vector3(0, 8.1, pos.z), 1.9, Color(0.92, 0.88, 0.78))


func _build_mosque(pos: Vector3) -> void:
	_add_box(self, Vector3(8, 4.2, 8), pos + Vector3(0, 2.1, 0), WHITE)
	_add_box(self, Vector3(8.4, 0.35, 8.4), pos + Vector3(0, 4.35, 0), Color(0.3, 0.55, 0.45), false)
	for x in [-2.4, 0.0, 2.4]:
		_add_arch(pos.x + x, 0.2, pos.z + 4.06, 1.3, 2.0, Color(0.3, 0.55, 0.45))
	_add_dome(pos + Vector3(0, 4.5, 0), 2.1, WHITE)
	for x in [-3.7, 3.7]:
		_add_cylinder(self, 0.3, 0.36, 8.0, pos + Vector3(x, 4.0, 3.7), WHITE)
		_add_dome(pos + Vector3(x, 8.0, 3.7), 0.45, Color(0.3, 0.55, 0.45))


func _make_building(base_pos: Vector3, size: Vector3, color: Color, _building_name: String) -> void:
	var center := base_pos + Vector3(0, size.y * 0.5, 0)
	_add_box(self, size, center, color)
	_add_box(self, Vector3(size.x + 0.1, 0.5, size.z + 0.1), base_pos + Vector3(0, 0.25, 0), color.darkened(0.3), false)
	# Sloped corrugated-tin roof.
	var roof := PrismMesh.new()
	roof.size = Vector3(size.z + 0.9, 1.5, size.x + 0.9)
	var mesh := MeshInstance3D.new()
	mesh.mesh = roof
	mesh.material_override = _make_material(Color(0.47, 0.33, 0.27))
	mesh.position = base_pos + Vector3(0, size.y + 0.75, 0)
	mesh.rotation.y = PI * 0.5
	add_child(mesh)
	var front_z := base_pos.z + size.z * 0.5 + 0.06
	_add_box(self, Vector3(1.3, 2.2, 0.12), Vector3(base_pos.x, 1.1, front_z), Color(0.2, 0.36, 0.3), false)
	for side in [-1.0, 1.0]:
		var x: float = base_pos.x + side * (size.x * 0.3)
		_add_box(self, Vector3(1.2, 1.3, 0.1), Vector3(x, 1.8, front_z), WHITE, false)
		_add_box(self, Vector3(1.0, 1.1, 0.12), Vector3(x, 1.8, front_z + 0.01), Color(0.2, 0.36, 0.3), false)
		_add_box(self, Vector3(0.05, 1.1, 0.14), Vector3(x, 1.8, front_z + 0.01), WHITE, false)


func _build_skyline() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1952
	var colors := [Color(0.62, 0.45, 0.38), Color(0.75, 0.68, 0.56), Color(0.58, 0.55, 0.52)]
	for i in 11:
		var along := -30.0 + i * 6.0
		var height := rng.randf_range(4.0, 9.0)
		_add_box(self, Vector3(5.2, height, 3.0), Vector3(along, height * 0.5, -34.5), colors[i % 3], false)
		for side in [-34.5, 34.5]:
			height = rng.randf_range(3.0, 7.0)
			_add_box(self, Vector3(3.0, height, 5.2), Vector3(side, height * 0.5, along), colors[(i + 1) % 3], false)
		_add_box(self, Vector3(5.2, 3.0, 3.0), Vector3(along, 1.5, 34.5), colors[(i + 2) % 3], false)


func _build_clock_tower(pos: Vector3) -> void:
	_add_box(self, Vector3(2.2, 8.0, 2.2), pos + Vector3(0, 4.0, 0), Color(0.64, 0.23, 0.17))
	for y in [2.6, 5.4, 8.0]:
		_add_box(self, Vector3(2.5, 0.25, 2.5), pos + Vector3(0, y, 0), CREAM, false)
	var face := _add_cylinder(self, 0.7, 0.7, 0.1, pos + Vector3(0, 6.8, 1.14), WHITE)
	face.rotation.x = PI * 0.5
	_add_box(self, Vector3(0.08, 0.55, 0.05), pos + Vector3(0, 7.0, 1.21), DARK_ROOF, false)
	_add_box(self, Vector3(0.4, 0.08, 0.05), pos + Vector3(0.16, 6.8, 1.21), DARK_ROOF, false)
	_add_dome(pos + Vector3(0, 8.1, 0), 1.0, CREAM)


func _build_trees() -> void:
	var spots := [
		Vector3(-6, 0, -2.5), Vector3(5.5, 0, -4), Vector3(-5, 0, 13.5),
		Vector3(6.5, 0, 14), Vector3(-9, 0, 0.5), Vector3(9.5, 0, -0.5),
		Vector3(-12, 0, -13), Vector3(11, 0, -16), Vector3(-9, 0, 7),
		Vector3(10, 0, 2), Vector3(-6, 0, 20), Vector3(5, 0, 23),
		Vector3(-17, 0, 7), Vector3(18, 0, 4), Vector3(-8, 0, -22), Vector3(7, 0, -23),
	]
	for i in spots.size():
		if i % 4 == 3:
			_make_palm(spots[i])
		else:
			# Every third tree is a shimul in February bloom.
			_make_tree(spots[i], i % 3 == 0)
	# Grass tufts.
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for i in 260:
		var spot := Vector3(rng.randf_range(-24, 24), 0.1, rng.randf_range(-26, 26))
		if absf(spot.x) < 3.2 or absf(spot.z - 4.0) < 2.4:
			continue
		var tuft := _add_cylinder(self, 0.0, 0.14, 0.26, spot, LEAF.lightened(0.12 if i % 2 == 0 else 0.0))
		(tuft.mesh as CylinderMesh).radial_segments = 4


func _make_tree(pos: Vector3, blooming: bool = false) -> void:
	_add_cylinder(self, 0.18, 0.34, 2.8, pos + Vector3(0, 1.4, 0), TRUNK)
	var trunk_body := _add_box(self, Vector3(0.45, 2.0, 0.45), pos + Vector3(0, 1.0, 0), TRUNK)
	trunk_body.get_child(0).visible = false
	var leaf := Color(0.19, 0.40, 0.17)
	var top := Color(0.82, 0.19, 0.10) if blooming else Color(0.29, 0.52, 0.2)
	for branch in [[Vector3(0, 3.4, 0), 1.35, leaf], [Vector3(1.0, 3.0, 0.3), 0.9, leaf],
			[Vector3(-0.95, 3.15, -0.2), 0.95, leaf], [Vector3(0.25, 4.25, 0.1), 0.95, top],
			[Vector3(-0.45, 3.7, 0.8), 0.7, top], [Vector3(0.7, 3.8, -0.6), 0.7, top]]:
		_add_sphere(self, branch[1], pos + branch[0], branch[2], 0.8)


func _make_palm(pos: Vector3) -> void:
	_add_cylinder(self, 0.14, 0.24, 6.0, pos + Vector3(0, 3.0, 0), Color(0.5, 0.42, 0.3))
	for i in 8:
		var angle := TAU * i / 8.0
		var frond := _add_sphere(self, 1.0, pos + Vector3(cos(angle) * 0.95, 5.9, sin(angle) * 0.95), Color(0.24, 0.5, 0.18))
		frond.scale = Vector3(1.2, 0.09, 0.28)
		frond.rotation = Vector3(0, -angle, -0.35)
	for i in 3:
		_add_sphere(self, 0.18, pos + Vector3(cos(i * 2.1) * 0.25, 5.65, sin(i * 2.1) * 0.25), Color(0.45, 0.55, 0.2))


func _build_lamps() -> void:
	for pos in [Vector3(-2.9, 0, 9), Vector3(2.9, 0, 9), Vector3(-2.9, 0, -2), Vector3(2.9, 0, -2), Vector3(-2.9, 0, 1), Vector3(2.9, 0, 14)]:
		_add_cylinder(self, 0.06, 0.1, 3.2, pos + Vector3(0, 1.6, 0), Color(0.1, 0.14, 0.12))
		_add_box(self, Vector3(0.34, 0.4, 0.34), pos + Vector3(0, 3.35, 0), Color(1.0, 0.86, 0.5), false)
		_add_cylinder(self, 0.0, 0.34, 0.22, pos + Vector3(0, 3.66, 0), Color(0.1, 0.14, 0.12))


## Invisible walls so nobody walks off the edge of the world.
func _build_boundary() -> void:
	for wall in [[Vector3(52, 6, 1), Vector3(0, 3, -27)], [Vector3(52, 6, 1), Vector3(0, 3, 27)],
			[Vector3(1, 6, 56), Vector3(-25, 3, 0)], [Vector3(1, 6, 56), Vector3(25, 3, 0)]]:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = wall[0]
		shape.shape = box
		body.add_child(shape)
		body.position = wall[1]
		add_child(body)


## Merge all static scenery into one mesh per material. Hundreds of
## draw calls become a few dozen, which matters on phones and Web.
func _bake_static() -> void:
	var tools: Dictionary = {}
	var baked: Array = []
	_collect_static(self, Transform3D.IDENTITY, tools, baked)
	for mat in tools:
		var merged := MeshInstance3D.new()
		merged.mesh = (tools[mat] as SurfaceTool).commit()
		merged.material_override = mat
		add_child(merged)
	for mesh in baked:
		mesh.queue_free()


func _collect_static(node: Node, xform: Transform3D, tools: Dictionary, baked: Array) -> void:
	for child in node.get_children():
		if child is Interactable or not child is Node3D or not (child as Node3D).visible:
			continue
		var child_xform: Transform3D = xform * (child as Node3D).transform
		var instance := child as MeshInstance3D
		if instance != null and instance.material_override != null:
			var mat := instance.material_override
			if not tools.has(mat):
				tools[mat] = SurfaceTool.new()
			(tools[mat] as SurfaceTool).append_from(instance.mesh, 0, child_xform)
			baked.append(instance)
		_collect_static(child, child_xform, tools, baked)


func _build_notice_board() -> void:
	var board := NoticeBoard.new()
	board.position = Vector3(1.6, 0, 5.4)
	board.rotation.y = deg_to_rad(180.0)  # faces the spawn plaza (+Z)
	board.prompt_text = tr("hud_prompt_interact")
	add_child(board)

	# Legs + board panel + paper, as children of the interactable.
	_add_cylinder(board, 0.06, 0.06, 1.4, Vector3(-0.7, 0.7, 0), TRUNK)
	_add_cylinder(board, 0.06, 0.06, 1.4, Vector3(0.7, 0.7, 0), TRUNK)
	_add_box(board, Vector3(1.8, 1.1, 0.1), Vector3(0, 1.5, 0), Color(0.45, 0.32, 0.2), false)
	_add_box(board, Vector3(1.4, 0.8, 0.05), Vector3(0, 1.5, -0.08), Color(0.95, 0.93, 0.85), false)

	board.info_requested.connect(func(title: String, body: String) -> void:
		info_requested.emit(title, body)
	)


func _build_memorial() -> void:
	var spot := MemorialSpot.new()
	spot.position = Vector3(0, 0, -18)
	spot.prompt_text = tr("hud_prompt_interact")
	add_child(spot)
	spot.info_requested.connect(func(title: String, body: String) -> void:
		info_requested.emit(title, body)
	)
	spot.cutscene_requested.connect(func(cutscene_id: String) -> void:
		cutscene_requested.emit(cutscene_id)
	)


func _build_rickshaw(pos: Vector3 = Vector3(7.5, 0, -1)) -> void:
	# Simple rickshaw: frame, seat, handlebars and two wheels.
	_add_box(self, Vector3(0.3, 0.3, 2.2), pos + Vector3(0, 0.7, 0), Color(0.2, 0.2, 0.22), false)
	_add_box(self, Vector3(1.0, 0.15, 1.2), pos + Vector3(0, 0.95, 0.5), Color(0.7, 0.2, 0.2), false)
	_add_box(self, Vector3(1.0, 0.6, 0.1), pos + Vector3(0, 1.25, 1.05), Color(0.7, 0.2, 0.2), false)
	_add_cylinder(self, 0.05, 0.05, 1.0, pos + Vector3(0, 1.1, -1.0), Color(0.2, 0.2, 0.22))
	var front_wheel := _add_cylinder(self, 0.55, 0.55, 0.08, pos + Vector3(0, 0.55, -1.15), Color(0.1, 0.1, 0.1))
	front_wheel.rotation.z = deg_to_rad(90.0)
	var rear_wheel := _add_cylinder(self, 0.4, 0.4, 0.08, pos + Vector3(0, 0.4, 0.9), Color(0.1, 0.1, 0.1))
	rear_wheel.rotation.z = deg_to_rad(90.0)


func _spawn_npcs() -> void:
	_spawn([
		{"npc_id": "npc_abdul", "name": "Abdul — Student", "name_bn": "আব্দুল — ছাত্র", "pos": Vector3(-3.4, 0, 2), "radius": 1.5, "dialogue_id": "dialogue_abdul_intro",
			"outfit": {"style": "pajama", "shirt": Color(0.93, 0.92, 0.86), "lower": Color(0.85, 0.83, 0.76)}},
		{"npc_id": "npc_rahim", "name": "Rahim — Rickshaw Puller", "name_bn": "রহিম — রিকশাচালক", "pos": Vector3(6.5, 0, -0.5), "radius": 1.5, "dialogue_id": "dialogue_rahim_intro",
			"outfit": {"style": "lungi", "shirt": Color(0.72, 0.6, 0.42), "lower": Color(0.2, 0.35, 0.45), "skin": Color(0.5, 0.33, 0.22)}},
		{"npc_id": "npc_begum", "name": "Mrs. Begum — Teacher", "name_bn": "মিসেস বেগম — শিক্ষিকা", "pos": Vector3(-5, 0, -6), "radius": 1.5, "dialogue_id": "dialogue_begum_intro",
			"outfit": {"style": "sari", "shirt": Color(0.45, 0.16, 0.2), "lower": Color(0.9, 0.82, 0.6), "scale": 0.96}},
		{"npc_id": "npc_kaloo", "name": "Kaloo — Vendor", "name_bn": "কালু — ফেরিওয়ালা", "pos": Vector3(-5.6, 0, 8), "radius": 0.8, "dialogue_id": "dialogue_kaloo_intro",
			"outfit": {"style": "lungi", "shirt": Color(0.88, 0.62, 0.3), "lower": Color(0.35, 0.2, 0.35), "beard": Color(0.1, 0.08, 0.07)}},
		{"npc_id": "npc_fatema", "name": "Fatema — Schoolgirl", "name_bn": "ফাতেমা — স্কুলছাত্রী", "pos": Vector3(4, 0, 11), "radius": 1.5, "dialogue_id": "dialogue_fatema_intro",
			"outfit": {"style": "sari", "shirt": Color(0.95, 0.95, 0.95), "lower": Color(0.2, 0.3, 0.55), "scale": 0.8}},
		{"npc_id": "npc_majid", "name": "Majid — Bus Driver", "name_bn": "মজিদ — বাসচালক", "pos": Vector3(8, 0, 4), "radius": 3.0, "dialogue_id": "",
			"outfit": {"style": "trousers", "shirt": Color(0.3, 0.42, 0.5), "lower": Color(0.2, 0.2, 0.22)}},
		{"npc_id": "npc_haji", "name": "Haji Karim — Elder", "name_bn": "হাজী করিম — মুরব্বি", "pos": Vector3(-4, 0, -9), "radius": 2.0, "dialogue_id": "",
			"outfit": {"style": "pajama", "shirt": Color(0.96, 0.96, 0.94), "lower": Color(0.9, 0.9, 0.88), "cap": Color(0.97, 0.97, 0.95), "beard": Color(0.85, 0.85, 0.83)}},
		{"npc_id": "npc_walker_1", "name": "", "name_bn": "", "pos": Vector3(1.5, 0, -7), "radius": 2.5, "dialogue_id": "",
			"outfit": {"style": "sari", "shirt": Color(0.2, 0.4, 0.3), "lower": Color(0.75, 0.3, 0.2)}},
		{"npc_id": "npc_walker_2", "name": "", "name_bn": "", "pos": Vector3(-10, 0, 4), "radius": 5.0, "dialogue_id": "",
			"outfit": {"style": "lungi", "shirt": Color(0.6, 0.7, 0.75), "lower": Color(0.3, 0.4, 0.25)}},
		{"npc_id": "npc_walker_3", "name": "", "name_bn": "", "pos": Vector3(11, 0, 5), "radius": 4.0, "dialogue_id": "",
			"outfit": {"style": "trousers", "shirt": Color(0.92, 0.9, 0.82), "lower": Color(0.35, 0.28, 0.2)}},
	])


func _spawn(defs: Array) -> void:
	var bangla := TranslationServer.get_locale().begins_with("bn")
	for definition in defs:
		var npc: NPC = NPC_SCENE.instantiate() as NPC
		npc.position = definition["pos"]
		npc.npc_id = definition["npc_id"]
		npc.display_name = definition.get("name_bn" if bangla else "name", definition["name"])
		npc.dialogue_id = definition["dialogue_id"]
		npc.wander_radius = definition["radius"]
		npc.outfit = definition.get("outfit", {})
		npc.body_color = definition.get("color", Color(0.8, 0.8, 0.75))
		if npc.dialogue_id != "":
			npc.prompt_text = tr("hud_prompt_talk")
		add_child(npc)
		if npc.dialogue_id == "":
			npc.remove_from_group("interactable")


# --- Phase 3: Dhaka 1952 street life -----------------------------------------

func _build_street() -> void:
	# East-west tram line (Dhaka's trams ran until the 1960s).
	for z in [3.4, 4.6]:
		_add_box(self, Vector3(34, 0.05, 0.08), Vector3(0, 0.045, z), Color(0.22, 0.22, 0.24), false)


func _build_university_gate() -> void:
	var gate_z := -6.0
	for x in [-2.9, 2.9]:
		_add_box(self, Vector3(0.8, 4.2, 0.8), Vector3(x, 2.1, gate_z), Color(0.64, 0.23, 0.17))
		_add_dome(Vector3(x, 4.2, gate_z), 0.45, CREAM)
	_add_box(self, Vector3(5.2, 0.7, 0.4), Vector3(0, 3.8, gate_z), CREAM, false)
	var label := Label3D.new()
	label.text = "ঢাকা বিশ্ববিদ্যালয়"
	label.font_size = 96
	label.pixel_size = 0.004
	label.modulate = Color(0.35, 0.1, 0.08)
	label.outline_size = 0
	label.position = Vector3(0, 3.8, gate_z + 0.23)
	add_child(label)


func _build_tram() -> void:
	# A parked tram on the east-west line.
	var pos := Vector3(-11, 0, 4)
	_add_box(self, Vector3(5.4, 1.1, 1.9), pos + Vector3(0, 1.1, 0), Color(0.16, 0.34, 0.24))
	_add_box(self, Vector3(5.4, 0.9, 1.9), pos + Vector3(0, 2.1, 0), Color(0.9, 0.83, 0.62))
	_add_box(self, Vector3(5.7, 0.2, 2.1), pos + Vector3(0, 2.65, 0), DARK_ROOF)
	for i in 6:
		for z in [-0.96, 0.96]:
			_add_box(self, Vector3(0.6, 0.6, 0.04), pos + Vector3(-2.1 + i * 0.84, 2.1, z), Color(0.18, 0.24, 0.3), false)
	for wheel_x in [-2.0, -1.2, 1.2, 2.0]:
		for z in [-0.85, 0.85]:
			var wheel := _add_cylinder(self, 0.36, 0.36, 0.1, pos + Vector3(wheel_x, 0.4, z), Color(0.1, 0.1, 0.1))
			wheel.rotation.x = PI * 0.5
	_add_cylinder(self, 0.03, 0.03, 1.6, pos + Vector3(0, 3.4, 0), DARK_ROOF)


func _build_market() -> void:
	# Three vendor stalls with striped awnings, crates and produce,
	# on the west side of the plaza.
	var stall_defs := [
		{"pos": Vector3(-6.5, 0, 6.5), "rot": 0.0, "goods": Color(0.85, 0.4, 0.15)},
		{"pos": Vector3(-6.5, 0, 9.5), "rot": 0.0, "goods": Color(0.9, 0.75, 0.2)},
		{"pos": Vector3(-9.5, 0, 8.0), "rot": 90.0, "goods": Color(0.5, 0.75, 0.3)},
	]
	for definition in stall_defs:
		var pos: Vector3 = definition["pos"]
		var rot_y := deg_to_rad(float(definition["rot"]))
		var stall := Node3D.new()
		stall.position = pos
		stall.rotation.y = rot_y
		add_child(stall)
		# Table + legs
		_add_box(stall, Vector3(2.2, 0.12, 1.1), Vector3(0, 0.85, 0), Color(0.4, 0.3, 0.2), false)
		for leg_x in [-1.0, 1.0]:
			_add_cylinder(stall, 0.05, 0.05, 0.85, Vector3(leg_x, 0.42, 0.4), Color(0.3, 0.22, 0.15))
		# Awnings: two slanted boards, alternating colours.
		_add_box(stall, Vector3(2.4, 0.06, 1.4), Vector3(0, 2.0, -0.25), Color(0.8, 0.25, 0.2), false).rotation.x = deg_to_rad(-18.0)
		_add_box(stall, Vector3(2.4, 0.06, 1.4), Vector3(0, 2.0, 0.55), Color(0.9, 0.85, 0.7), false).rotation.x = deg_to_rad(-18.0)
		# Poles
		for pole_x in [-1.1, 1.1]:
			_add_cylinder(stall, 0.05, 0.05, 2.0, Vector3(pole_x, 1.0, 0.65), Color(0.3, 0.22, 0.15))
		# Crates + produce
		_add_box(stall, Vector3(0.7, 0.45, 0.5), Vector3(-0.6, 1.15, 0), Color(0.55, 0.42, 0.28), false)
		_add_box(stall, Vector3(0.7, 0.45, 0.5), Vector3(0.6, 1.15, 0), Color(0.55, 0.42, 0.28), false)
		for i in 4:
			_add_sphere(stall, 0.16, Vector3(-0.7 + i * 0.45, 1.05, 0.15), definition["goods"])


func _build_benches() -> void:
	for pos in [Vector3(-3.5, 0, 4), Vector3(3.5, 0, 4), Vector3(-3.5, 0, 12), Vector3(3.5, 0, 12)]:
		_add_box(self, Vector3(1.8, 0.1, 0.5), pos + Vector3(0, 0.45, 0), Color(0.4, 0.3, 0.2), false)
		_add_box(self, Vector3(1.8, 0.5, 0.08), pos + Vector3(0, 0.85, -0.24), Color(0.4, 0.3, 0.2), false)
		for leg_x in [-0.75, 0.75]:
			_add_box(self, Vector3(0.1, 0.45, 0.45), pos + Vector3(leg_x, 0.22, 0), Color(0.25, 0.22, 0.2), false)


# --- Phase 4: 1971 refugee camp ----------------------------------------------

func _build_1971_world() -> void:
	# Muddy ground and dirt paths for the camp.
	_add_box(self, Vector3(64, 1, 64), Vector3(0, -0.5, 0), Color(0.45, 0.38, 0.28))
	_build_ground_body_texture(Color(0.33, 0.29, 0.19), Color(0.52, 0.45, 0.3), Vector2(64, 64), 0.004)
	_build_skyline()
	_add_box(self, Vector3(3.5, 0.04, 34), Vector3(0, 0.02, 0), DIRT, false)
	_add_box(self, Vector3(30, 0.04, 3.5), Vector3(0, 0.02, 4), DIRT, false)
	_build_1971_tents()
	_build_1971_well()
	_build_1971_ration_table()
	_build_1971_radio_mast()
	_build_1971_gate()
	_build_1971_sandbags()
	# Phase 18: the river at the north edge, with the boat that gets you out.
	_build_1971_river()
	_build_trees()
	_spawn_1971_npcs()


func _make_tent(pos: Vector3, rot_y: float) -> void:
	# Two slanted canvas boards meeting at a ridge, over a wooden frame.
	var tent := Node3D.new()
	tent.position = pos
	tent.rotation.y = rot_y
	# Phase 17: canvas is cover during a blackout (see BlackoutDrill).
	tent.add_to_group("shelter")
	add_child(tent)
	var left := _add_box(tent, Vector3(2.4, 0.06, 2.2), Vector3(0, 1.1, -0.55), Color(0.75, 0.68, 0.5), false)
	left.rotation.x = deg_to_rad(38.0)
	var right := _add_box(tent, Vector3(2.4, 0.06, 2.2), Vector3(0, 1.1, 0.55), Color(0.7, 0.62, 0.45), false)
	right.rotation.x = deg_to_rad(-38.0)
	for leg_x in [-1.0, 1.0]:
		_add_cylinder(tent, 0.05, 0.05, 1.2, Vector3(leg_x, 0.6, 0.8), TRUNK)
		_add_cylinder(tent, 0.05, 0.05, 1.2, Vector3(leg_x, 0.6, -0.8), TRUNK)
	_add_box(tent, Vector3(2.0, 0.1, 1.6), Vector3(0, 0.05, 0), Color(0.5, 0.42, 0.32), false)


func _build_1971_tents() -> void:
	var tent_defs := [
		{"pos": Vector3(-8, 0, 4), "rot": 20.0},
		{"pos": Vector3(-6.5, 0, 8), "rot": -15.0},
		{"pos": Vector3(7, 0, 5), "rot": -25.0},
		{"pos": Vector3(8.5, 0, 9), "rot": 10.0},
		{"pos": Vector3(-9, 0, -2), "rot": 30.0},
		{"pos": Vector3(9, 0, -3), "rot": -20.0},
		{"pos": Vector3(0, 0, -6), "rot": 0.0},
		{"pos": Vector3(-3, 0, 11), "rot": 15.0},
		{"pos": Vector3(3, 0, 11), "rot": -10.0},
	]
	for definition in tent_defs:
		_make_tent(definition["pos"], float(definition["rot"]))


func _build_1971_well() -> void:
	var pos := Vector3(-5, 0, 1)
	_add_cylinder(self, 0.9, 1.0, 1.1, pos + Vector3(0, 0.55, 0), Color(0.55, 0.55, 0.58))
	_add_cylinder(self, 0.75, 0.75, 0.05, pos + Vector3(0, 1.1, 0), Color(0.15, 0.25, 0.4))
	for pole_x in [-1.2, 1.2]:
		_add_cylinder(self, 0.06, 0.06, 2.4, pos + Vector3(pole_x, 1.2, 0), TRUNK)
	_add_box(self, Vector3(3.0, 0.08, 0.5), pos + Vector3(0, 2.4, 0), Color(0.6, 0.45, 0.3), false)
	_add_box(self, Vector3(0.5, 0.4, 0.5), pos + Vector3(0, 1.35, 0), Color(0.35, 0.3, 0.25), false)
	var point := InfoPoint.new()
	point.position = pos + Vector3(0, 0, 2.0)
	point.target_id = "camp_well"
	point.prompt_text = tr("hud_prompt_interact")
	point.info_title_key = "well_1971_title"
	point.info_body_key = "well_1971_body"
	add_child(point)
	point.info_requested.connect(func(title: String, body: String) -> void:
		info_requested.emit(title, body)
	)


func _build_1971_ration_table() -> void:
	var pos := Vector3(5, 0, 2)
	_add_box(self, Vector3(2.6, 0.12, 1.2), pos + Vector3(0, 0.9, 0), Color(0.4, 0.3, 0.2), false)
	for leg in [Vector3(-1.15, 0.45, 0.45), Vector3(1.15, 0.45, 0.45), Vector3(-1.15, 0.45, -0.45), Vector3(1.15, 0.45, -0.45)]:
		_add_cylinder(self, 0.05, 0.05, 0.9, pos + leg, Color(0.3, 0.22, 0.15))
	# Sacks of grain on the table.
	for i in 3:
		var sack := _add_sphere(self, 0.32, pos + Vector3(-0.8 + i * 0.8, 1.15, 0), Color(0.82, 0.75, 0.55))
		sack.scale.y = 0.8
	var point := InfoPoint.new()
	point.position = pos + Vector3(0, 0, 1.4)
	point.target_id = "ration_table"
	point.prompt_text = tr("hud_prompt_interact")
	point.info_title_key = "ration_1971_title"
	point.info_body_key = "ration_1971_body"
	add_child(point)
	point.info_requested.connect(func(title: String, body: String) -> void:
		info_requested.emit(title, body)
	)


func _build_1971_radio_mast() -> void:
	var pos := Vector3(-8, 0, -8)
	_add_cylinder(self, 0.08, 0.15, 9.0, pos + Vector3(0, 4.5, 0), Color(0.4, 0.38, 0.35))
	for height in [3.0, 5.0, 7.0, 8.5]:
		_add_box(self, Vector3(1.6, 0.06, 0.06), pos + Vector3(0, height, 0), Color(0.4, 0.38, 0.35), false)
	# A small hut with a radio set beside the mast.
	_add_box(self, Vector3(2.4, 1.8, 2.0), pos + Vector3(2.2, 0.9, 1.0), Color(0.55, 0.48, 0.38))
	_add_box(self, Vector3(2.8, 0.2, 2.4), pos + Vector3(2.2, 1.9, 1.0), DARK_ROOF)
	_add_box(self, Vector3(0.8, 0.5, 0.3), pos + Vector3(2.2, 1.1, 0.0), Color(0.15, 0.2, 0.15), false)
	var point := InfoPoint.new()
	point.position = pos + Vector3(2.2, 0.0, 2.4)
	point.target_id = "camp_radio"
	point.prompt_text = tr("hud_prompt_interact")
	point.info_title_key = "radio_1971_title"
	point.info_body_key = "radio_1971_body"
	add_child(point)
	point.info_requested.connect(func(title: String, body: String) -> void:
		info_requested.emit(title, body)
	)


func _build_1971_river() -> void:
	# A wide strip of water along the north edge, a mud jetty and a country
	# boat. The boat carries the group the river cutscene is played at.
	var river := Node3D.new()
	river.name = "River1971"
	river.add_to_group("river_1971")
	add_child(river)
	_add_box(river, Vector3(64, 0.08, 16), Vector3(0, -0.02, -31), Color(0.13, 0.27, 0.35), false)
	# Reeds and a mud bank where the water meets the camp.
	_add_box(river, Vector3(64, 0.1, 1.4), Vector3(0, 0.0, -22.6), Color(0.38, 0.32, 0.2), false)
	for x in [-22.0, -14.0, 16.0, 24.0]:
		_add_box(river, Vector3(1.6, 0.5, 0.8), Vector3(x, 0.25, -23.2), Color(0.24, 0.34, 0.18), false)
	# Jetty: four posts and a plank walk.
	for x in [-2.4, -0.8, 0.8, 2.4]:
		_add_cylinder(river, 0.09, 0.09, 1.2, Vector3(x, 0.6, -23.8), Color(0.34, 0.26, 0.17))
	_add_box(river, Vector3(6.0, 0.12, 1.4), Vector3(0, 1.16, -23.8), Color(0.5, 0.4, 0.28), false)

	var point := InfoPoint.new()
	point.name = "BoatPoint"
	point.position = Vector3(0.0, 0.0, -23.0)
	point.target_id = "boat_1971"
	point.prompt_text = tr("hud_prompt_interact")
	point.info_title_key = "boat_1971_title"
	point.info_body_key = "boat_1971_body"
	add_child(point)
	point.info_requested.connect(func(title: String, body: String) -> void:
		info_requested.emit(title, body)
	)
	point.cutscene_requested.connect(func(cutscene_id: String) -> void:
		cutscene_requested.emit(cutscene_id)
	)

	# Phase 19/20: the far bank the boat is rowed to. A whole small place:
	# sand, huts, a drying rack, a ferry landing and the signal fire (the
	# fire itself is spawned after the bake, in _post_build).
	_add_box(self, Vector3(56, 0.6, 10.0), Vector3(0, 0.2, -44.0), Color(0.52, 0.45, 0.31), true)
	# A worn path along the bank, from the landing to the fire.
	_add_box(self, Vector3(30, 0.04, 1.6), Vector3(-4, 0.51, -41.5), Color(0.42, 0.36, 0.25), false)
	# Two huts: the fisher's, and a lean-to for the ferrymen.
	_add_box(self, Vector3(3.0, 2.2, 3.0), Vector3(-2.5, 1.6, -42.5), Color(0.58, 0.5, 0.36), true)
	_add_box(self, Vector3(3.6, 0.16, 3.6), Vector3(-2.5, 2.8, -42.5), Color(0.42, 0.33, 0.22), false)
	_add_box(self, Vector3(0.9, 1.6, 0.12), Vector3(-2.5, 1.3, -41.0), Color(0.24, 0.18, 0.12), false)
	_add_box(self, Vector3(4.0, 2.0, 3.0), Vector3(12.0, 1.5, -45.0), Color(0.5, 0.44, 0.32), true)
	_add_box(self, Vector3(4.4, 0.14, 3.4), Vector3(12.0, 2.5, -45.0), Color(0.38, 0.3, 0.2), false)
	# Drying rack with nets on it.
	for x in [-6.0, 5.0]:
		_add_cylinder(self, 0.09, 0.09, 2.2, Vector3(x, 1.1, -43.8), Color(0.3, 0.24, 0.15))
	_add_box(self, Vector3(0.12, 0.12, 8.0), Vector3(-0.5, 2.2, -43.8), Color(0.34, 0.28, 0.18), false)
	for i in 3:
		_add_box(self, Vector3(2.4, 1.0, 0.06), Vector3(-4.5 + i * 4.0, 1.7, -43.8),
			Color(0.36, 0.36, 0.3), false)
	# Ferry landing: a short jetty, mooring posts and a lamp.
	for x in [6.4, 9.6]:
		_add_cylinder(self, 0.1, 0.1, 1.4, Vector3(x, 0.7, -39.6), Color(0.32, 0.25, 0.16))
	_add_box(self, Vector3(4.4, 0.12, 1.4), Vector3(8.0, 1.2, -39.4), Color(0.46, 0.38, 0.26), false)
	_add_cylinder(self, 0.08, 0.08, 2.6, Vector3(10.6, 0.5, -42.0), Color(0.34, 0.3, 0.2))
	_add_box(self, Vector3(0.3, 0.3, 0.3), Vector3(10.6, 3.2, -42.0), Color(1.0, 0.88, 0.6), false)
	# Reeds and a couple of stumps so the edges are not a clean rectangle.
	for i in 5:
		_add_box(self, Vector3(1.4, 0.6, 0.9), Vector3(-24.0 + i * 11.0, 0.6, -47.6),
			Color(0.24, 0.34, 0.18), false)
	var bank_point := InfoPoint.new()
	bank_point.name = "FarBankPoint"
	bank_point.position = Vector3(-1.4, 0.5, -40.6)
	bank_point.target_id = "far_bank"
	bank_point.prompt_text = tr("hud_prompt_interact")
	bank_point.info_title_key = "far_bank_title"
	bank_point.info_body_key = "far_bank_body"
	bank_point.document_id = "document_1971_far_bank"
	add_child(bank_point)
	bank_point.info_requested.connect(func(title: String, body: String) -> void:
		info_requested.emit(title, body)
	)
	var ferry_point := InfoPoint.new()
	ferry_point.name = "FerryPoint"
	ferry_point.position = Vector3(8.0, 0.5, -43.0)
	ferry_point.target_id = "ferry_run"
	ferry_point.prompt_text = tr("hud_prompt_interact")
	ferry_point.info_title_key = "ferry_point_title"
	ferry_point.info_body_key = "ferry_point_body"
	ferry_point.document_id = "document_1971_ferry"
	add_child(ferry_point)
	ferry_point.info_requested.connect(func(title: String, body: String) -> void:
		info_requested.emit(title, body)
	)


## Chapter-specific things that carry their own script. Runs after the bake.
func _post_build(chapter: String) -> void:
	if chapter == "chapter_1971":
		_spawn_1971_boat()
		_spawn_1971_signal_fire()
		_spawn_1971_ferry()
	_spawn_building_doors()
	_spawn_pedestrian_crossing()
	if SaveSystem.get_current_chapter() == "chapter_2024":
		_spawn_heist_safe()
		_spawn_field_weapons()


## The boat the camp's last mission is played at — a real, rowable vehicle.
func _spawn_1971_boat() -> void:
	var boat := RowBoat.new()
	boat.name = "Boat1971"
	add_child(boat)
	boat.global_position = Vector3(0.0, 0.16, -26.2)
	# Bow up the river: a boat at the dock waits pointing at the far bank.
	boat.rotation.y = PI


## Phase 26: the zebra the traffic actually stops for, on the rickshaw road.
func _spawn_pedestrian_crossing() -> void:
	var crossing := PedestrianCrossing.new()
	crossing.position = Vector3(-6.0, 0.02, 3.4)
	crossing.rotation.y = PI * 0.5
	add_child(crossing)


## Phase 25: two guns left in the 2024 market — the automatic rifle and the
## shotgun. They are placed, not dropped, so they stay where they are put.
func _spawn_field_weapons() -> void:
	var spots: Array = [
		[Vector3(-19.0, 0.2, 7.0), "auto_rifle", 60],
		[Vector3(-14.0, 0.2, 16.0), "shotgun", 16],
	]
	for entry in spots:
		var pickup := WeaponPickup.new()
		pickup.weapon_kind = str(entry[1])
		pickup.rounds = int(entry[2])
		pickup.despawn = false
		add_child(pickup)
		pickup.global_position = entry[0]


## The clock-tower yard safe the heist is about.
func _spawn_heist_safe() -> void:
	var safe := HeistSafe.new()
	safe.position = Vector3(-11.6, 0.0, 10.2)
	safe.rotation.y = deg_to_rad(-20.0)
	add_child(safe)


## Phase 24: the two doors on the street that actually open.
func _spawn_building_doors() -> void:
	var places: Array = []
	if SaveSystem.get_current_chapter() == "chapter_1971":
		# The camp's tea stall and supply hut.
		places = [
			[Vector3(-8.0, 0.0, 6.5), "teahouse", "place_teahouse"],
			[Vector3(9.0, 0.0, 5.5), "shop", "place_shop"],
		]
	else:
		places = [
			[Vector3(13.0, 0.0, 13.4), "teahouse", "place_teahouse"],
			[Vector3(-17.0, 0.0, -0.8), "shop", "place_shop"],
		]
	for entry in places:
		var door := BuildingDoor.new()
		door.position = entry[0]
		door.rotation.y = PI
		door.interior_kind = str(entry[1])
		door.label_key = str(entry[2])
		add_child(door)


## The working ferry, tied up at the far-bank landing.
func _spawn_1971_ferry() -> void:
	var ferry := FerryBoat.new()
	ferry.name = "Ferry1971"
	add_child(ferry)
	ferry.global_position = Vector3(10.0, 0.16, -38.2)
	ferry.rotation.y = PI * 0.5


## The beacon on the far bank. Spawned after the bake, because its stones are
## primitives that the bake would otherwise merge into the scenery.
func _spawn_1971_signal_fire() -> void:
	var fire := SignalFire.new()
	fire.name = "SignalFire"
	add_child(fire)
	fire.position = Vector3(-14.0, 0.5, -41.5)
	fire.cutscene_requested.connect(func(cutscene_id: String) -> void:
		cutscene_requested.emit(cutscene_id)
	)


func _build_1971_gate() -> void:
	# Camp gate: two posts and a banner, where the cutscene plays.
	var gate_z := -12.0
	for x in [-2.4, 2.4]:
		_add_box(self, Vector3(0.7, 3.6, 0.7), Vector3(x, 1.8, gate_z), Color(0.5, 0.45, 0.38))
	_add_box(self, Vector3(5.6, 0.6, 0.5), Vector3(0, 3.3, gate_z), Color(0.2, 0.35, 0.2))
	var point := InfoPoint.new()
	point.position = Vector3(0, 0, gate_z + 2.0)
	point.target_id = "camp_gate"
	point.prompt_text = tr("hud_prompt_interact")
	point.info_title_key = "camp_gate_1971_title"
	point.info_body_key = "camp_gate_1971_body"
	add_child(point)
	point.cutscene_requested.connect(func(cutscene_id: String) -> void:
		cutscene_requested.emit(cutscene_id)
	)
	point.info_requested.connect(func(title: String, body: String) -> void:
		info_requested.emit(title, body)
	)


func _build_1971_sandbags() -> void:
	# Sandbag line along the west edge of the camp.
	for i in 6:
		_add_box(self, Vector3(1.2, 0.35, 0.7), Vector3(-11.0, 0.18 + (i % 2) * 0.35, -6.0 + i * 1.3), Color(0.62, 0.55, 0.4), false)


func _spawn_1971_npcs() -> void:
	_spawn([
		{"npc_id": "npc_rafiq", "name": "Rafiq — Freedom Fighter", "name_bn": "রফিক — মুক্তিযোদ্ধা", "pos": Vector3(-4, 0, 4), "radius": 2.0, "dialogue_id": "dialogue_rafiq_intro",
			"outfit": {"style": "lungi", "shirt": Color(0.32, 0.4, 0.26), "lower": Color(0.25, 0.3, 0.25), "beard": Color(0.08, 0.06, 0.05)}},
		{"npc_id": "npc_ayesha", "name": "Ayesha — Refugee Mother", "name_bn": "আয়েশা — শরণার্থী মা", "pos": Vector3(6, 0, 6), "radius": 1.5, "dialogue_id": "dialogue_ayesha_intro",
			"outfit": {"style": "sari", "shirt": Color(0.5, 0.3, 0.25), "lower": Color(0.75, 0.6, 0.45), "scale": 0.96}},
		{"npc_id": "npc_abu", "name": "Abu — Volunteer", "name_bn": "আবু — স্বেচ্ছাসেবক", "pos": Vector3(3, 0, 0), "radius": 2.0, "dialogue_id": "dialogue_volunteer_intro",
			"outfit": {"style": "trousers", "shirt": Color(0.6, 0.45, 0.25), "lower": Color(0.25, 0.22, 0.2)}},
		{"npc_id": "npc_elder", "name": "Elder — Haji Karim", "name_bn": "হাজী করিম — মুরব্বি", "pos": Vector3(-2, 0, 9), "radius": 2.0, "dialogue_id": "",
			"outfit": {"style": "pajama", "shirt": Color(0.9, 0.9, 0.86), "lower": Color(0.8, 0.8, 0.76), "cap": Color(0.9, 0.9, 0.86), "beard": Color(0.8, 0.8, 0.78)}},
	])
