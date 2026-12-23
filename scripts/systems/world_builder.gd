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
	# Autoloads are ready before the scene tree, so the chapter is
	# already known from the save.
	if SaveSystem.get_current_chapter() == "chapter_1971":
		_build_1971_world()
	else:
		_build_1952_world()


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
	_build_ground_patches()
	_spawn_npcs()


# --- Construction helpers ----------------------------------------------------

func _make_material(color: Color, roughness: float = 0.9) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	return mat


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

func _build_ground() -> void:
	_add_box(self, Vector3(64, 1, 64), Vector3(0, -0.5, 0), GRASS)


func _build_paths() -> void:
	_add_box(self, Vector3(3.5, 0.04, 34), Vector3(0, 0.02, 0), DIRT, false)  # main north-south road
	_add_box(self, Vector3(30, 0.04, 3.5), Vector3(0, 0.02, 4), DIRT, false)  # east-west plaza
	_add_box(self, Vector3(6, 0.04, 6), Vector3(0, 0.02, 8), DIRT, false)  # spawn plaza


func _build_buildings() -> void:
	_make_building(Vector3(0, 0, -14), Vector3(16, 7, 6), BRICK, "University Main Building")
	_make_building(Vector3(-14, 0, -6), Vector3(7, 4.5, 10), CREAM, "Market Building")
	_make_building(Vector3(13, 0, -8), Vector3(8, 5, 8), WHITE, "Mosque")
	_make_building(Vector3(12, 0, 8), Vector3(6, 3.5, 6), CREAM, "House")
	_make_building(Vector3(10, 0, 15), Vector3(6, 3.5, 6), BRICK, "House")
	_make_building(Vector3(-12, 0, 12), Vector3(6, 3.5, 6), WHITE, "House")
	_build_clock_tower(Vector3(-8, 0, 10))


func _make_building(base_pos: Vector3, size: Vector3, color: Color, _building_name: String) -> void:
	var center := base_pos + Vector3(0, size.y * 0.5, 0)
	_add_box(self, size, center, color)
	# Cornice: a slightly projecting band under the roof, classic for
	# 1950s Dhaka institutional buildings.
	_add_box(self, size + Vector3(0.35, 0.35, 0.35), center + Vector3(0, size.y * 0.5 - 0.18, 0), color.darkened(0.15), false)
	# Roof slab
	_add_box(self, size + Vector3(0.6, 0.4, 0.6), center + Vector3(0, size.y * 0.5 + 0.2, 0), DARK_ROOF)
	# Windows on the south (+Z) face — the side the player approaches from.
	var front_z := base_pos.z + size.z * 0.5 + 0.06
	var cols := maxi(2, int(size.x / 3.0))
	for i in cols:
		var x := base_pos.x - size.x * 0.5 + 1.5 + i * (size.x - 3.0) / maxf(float(cols - 1), 1.0)
		for row in 2:
			var y := 1.6 + row * 2.2
			if y < size.y - 0.6:
				_add_box(self, Vector3(1.2, 1.2, 0.12), Vector3(x, y, front_z), Color(0.12, 0.14, 0.18), false)
	# Door
	_add_box(self, Vector3(1.4, 2.2, 0.12), Vector3(base_pos.x, 1.1, front_z), Color(0.25, 0.18, 0.12), false)


func _build_clock_tower(pos: Vector3) -> void:
	_add_cylinder(self, 1.0, 1.3, 9.0, pos + Vector3(0, 4.5, 0), CREAM)
	_add_box(self, Vector3(3.2, 1.6, 3.2), pos + Vector3(0, 9.8, 0), WHITE)
	_add_cylinder(self, 0.1, 2.2, 1.6, pos + Vector3(0, 11.4, 0), DARK_ROOF)
	_add_sphere(self, 0.35, pos + Vector3(0, 12.4, 0), Color(0.85, 0.7, 0.3), 1.0)


func _build_trees() -> void:
	for pos in [
		Vector3(-5, 0, -2), Vector3(5, 0, -3), Vector3(-4, 0, 12),
		Vector3(7, 0, 12), Vector3(-7, 0, 0), Vector3(7, 0, -1),
		Vector3(-3, 0, -8), Vector3(4, 0, -9), Vector3(-9, 0, 6),
		Vector3(9, 0, 2),
	]:
		_make_tree(pos)


func _make_tree(pos: Vector3) -> void:
	_add_cylinder(self, 0.15, 0.22, 2.2, pos + Vector3(0, 1.1, 0), TRUNK)
	_add_sphere(self, 1.4, pos + Vector3(0, 3.2, 0), LEAF)
	_add_sphere(self, 1.0, pos + Vector3(0.5, 4.2, 0.2), LEAF)


func _build_lamps() -> void:
	for pos in [Vector3(-2.2, 0, 6), Vector3(2.2, 0, 6), Vector3(-2.2, 0, -2), Vector3(2.2, 0, -2)]:
		_add_cylinder(self, 0.08, 0.1, 3.2, pos + Vector3(0, 1.6, 0), Color(0.15, 0.15, 0.16))
		var bulb_mat := StandardMaterial3D.new()
		bulb_mat.albedo_color = Color(1.0, 0.9, 0.6)
		bulb_mat.emission_enabled = true
		bulb_mat.emission = Color(1.0, 0.85, 0.5)
		var bulb := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.18
		sphere.height = 0.36
		bulb.mesh = sphere
		bulb.material_override = bulb_mat
		bulb.position = pos + Vector3(0, 3.35, 0)
		add_child(bulb)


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
	var defs: Array[Dictionary] = [
		{"npc_id": "npc_abdul", "name": "Abdul — Student", "pos": Vector3(-4, 0, 2), "radius": 5.0, "dialogue_id": "dialogue_abdul_intro", "color": Color(0.2, 0.4, 0.7)},
		{"npc_id": "npc_rahim", "name": "Rahim — Rickshaw Puller", "pos": Vector3(6, 0, -2), "radius": 4.0, "dialogue_id": "dialogue_rahim_intro", "color": Color(0.55, 0.35, 0.2)},
		{"npc_id": "npc_begum", "name": "Mrs. Begum — Teacher", "pos": Vector3(-6, 0, -6), "radius": 4.0, "dialogue_id": "dialogue_begum_intro", "color": Color(0.75, 0.6, 0.35)},
		{"npc_id": "npc_kaloo", "name": "Kaloo — Vendor", "pos": Vector3(-6.5, 0, 7.8), "radius": 2.0, "dialogue_id": "dialogue_kaloo_intro", "color": Color(0.85, 0.6, 0.3)},
		{"npc_id": "npc_fatema", "name": "Fatema — Schoolgirl", "pos": Vector3(4, 0, 10), "radius": 3.0, "dialogue_id": "dialogue_fatema_intro", "color": Color(0.9, 0.85, 0.9)},
		{"npc_id": "npc_majid", "name": "Majid — Bus Driver", "pos": Vector3(8, 0, 3), "radius": 3.0, "dialogue_id": "", "color": Color(0.3, 0.4, 0.5)},
		{"npc_id": "npc_haji", "name": "Haji Karim — Elder", "pos": Vector3(-3, 0, -9), "radius": 3.0, "dialogue_id": "", "color": Color(0.7, 0.7, 0.7)},
	]
	for definition in defs:
		var npc: Node3D = NPC_SCENE.instantiate() as Node3D
		npc.position = definition["pos"]
		npc.set("npc_id", definition["npc_id"])
		npc.set("display_name", definition["name"])
		npc.set("dialogue_id", definition["dialogue_id"])
		npc.set("wander_radius", definition["radius"])
		npc.set("body_color", definition["color"])
		if str(definition["dialogue_id"]) != "":
			npc.set("prompt_text", tr("hud_prompt_talk"))
		add_child(npc)


# --- Phase 3: Dhaka 1952 street life -----------------------------------------

func _build_street() -> void:
	# North-south road with centre dashes and tram tracks (Dhaka had
	# tramways until 1971), plus raised sidewalks on both sides.
	_add_box(self, Vector3(3.6, 0.03, 34), Vector3(0, 0.03, 0), Color(0.35, 0.34, 0.33), false)
	for z in [-14.0, -11.0, -8.0, -5.0, -2.0, 1.0, 4.0, 7.0, 10.0, 13.0]:
		_add_box(self, Vector3(0.35, 0.04, 1.6), Vector3(0, 0.05, z), Color(0.9, 0.88, 0.8), false)
	for offset_x in [-0.9, 0.9]:
		_add_box(self, Vector3(0.08, 0.045, 34), Vector3(offset_x, 0.045, 0), Color(0.25, 0.25, 0.27), false)
	for offset_x in [-2.3, 2.3]:
		_add_box(self, Vector3(1.2, 0.12, 34), Vector3(offset_x, 0.06, 0), Color(0.55, 0.5, 0.45), false)


func _build_university_gate() -> void:
	# Campus gate: two pillars, an arch beam and a name sign, on the
	# main road in front of the university building.
	var gate_z := -6.0
	for x in [-2.4, 2.4]:
		_add_box(self, Vector3(0.8, 4.2, 0.8), Vector3(x, 2.1, gate_z), CREAM)
		_add_box(self, Vector3(1.1, 0.3, 1.1), Vector3(x, 4.35, gate_z), DARK_ROOF)
	_add_box(self, Vector3(6.2, 0.7, 0.6), Vector3(0, 3.9, gate_z), CREAM)
	var sign := MeshInstance3D.new()
	var sign_mesh := BoxMesh.new()
	sign_mesh.size = Vector3(4.6, 0.5, 0.08)
	sign.mesh = sign_mesh
	sign.position = Vector3(0, 3.55, gate_z + 0.35)
	sign.material_override = _make_material(Color(0.15, 0.3, 0.15))
	add_child(sign)
	var label := Label3D.new()
	label.text = "ঢাকা বিশ্ববিদ্যালয়"
	label.font_size = 96
	label.pixel_size = 0.004
	label.billboard = 1
	label.position = Vector3(0, 3.55, gate_z + 0.45)
	add_child(label)


func _build_tram() -> void:
	# A stationary Dhaka tram on the tracks, just south of the gate.
	var pos := Vector3(-0.9, 0, 1.5)
	_add_box(self, Vector3(1.9, 1.6, 5.4), pos + Vector3(0, 1.5, 0), Color(0.65, 0.2, 0.15))
	_add_box(self, Vector3(2.05, 0.25, 5.6), pos + Vector3(0, 2.4, 0), DARK_ROOF)
	# Window band
	_add_box(self, Vector3(1.94, 0.7, 4.6), pos + Vector3(0, 1.85, 0), Color(0.2, 0.28, 0.35), false)
	# Wheels
	for wheel_z in [-2.0, -1.2, 1.2, 2.0]:
		var wheel := _add_cylinder(self, 0.38, 0.38, 0.1, pos + Vector3(-0.95, 0.38, wheel_z), Color(0.12, 0.12, 0.12))
		wheel.rotation.z = deg_to_rad(90.0)
		var wheel2 := _add_cylinder(self, 0.38, 0.38, 0.1, pos + Vector3(0.95, 0.38, wheel_z), Color(0.12, 0.12, 0.12))
		wheel2.rotation.z = deg_to_rad(90.0)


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


func _build_ground_patches() -> void:
	# Subtle darker grass patches so the lawn does not look flat.
	for patch in [
		{"pos": Vector3(-9, 0.015, -4), "size": Vector3(5, 1, 4)},
		{"pos": Vector3(9, 0.015, -4), "size": Vector3(5, 1, 4)},
		{"pos": Vector3(-9, 0.015, 16), "size": Vector3(6, 1, 3)},
		{"pos": Vector3(9, 0.015, 16), "size": Vector3(6, 1, 3)},
	]:
		_add_box(self, patch["size"], patch["pos"], GRASS.darkened(0.12), false)


# --- Phase 4: 1971 refugee camp ----------------------------------------------

func _build_1971_world() -> void:
	# Muddy ground and dirt paths for the camp.
	_add_box(self, Vector3(64, 1, 64), Vector3(0, -0.5, 0), Color(0.45, 0.38, 0.28))
	_add_box(self, Vector3(3.5, 0.04, 34), Vector3(0, 0.02, 0), DIRT, false)
	_add_box(self, Vector3(30, 0.04, 3.5), Vector3(0, 0.02, 4), DIRT, false)
	_build_1971_tents()
	_build_1971_well()
	_build_1971_ration_table()
	_build_1971_radio_mast()
	_build_1971_gate()
	_build_1971_sandbags()
	_build_trees()
	_spawn_1971_npcs()


func _make_tent(pos: Vector3, rot_y: float) -> void:
	# Two slanted canvas boards meeting at a ridge, over a wooden frame.
	var tent := Node3D.new()
	tent.position = pos
	tent.rotation.y = rot_y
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
	var defs: Array[Dictionary] = [
		{"npc_id": "npc_rafiq", "name": "Rafiq — Freedom Fighter", "pos": Vector3(-4, 0, 4), "radius": 4.0, "dialogue_id": "dialogue_rafiq_intro", "color": Color(0.35, 0.5, 0.3)},
		{"npc_id": "npc_ayesha", "name": "Ayesha — Refugee Mother", "pos": Vector3(6, 0, 6), "radius": 3.0, "dialogue_id": "dialogue_ayesha_intro", "color": Color(0.75, 0.55, 0.45)},
		{"npc_id": "npc_abu", "name": "Abu — Volunteer", "pos": Vector3(3, 0, 0), "radius": 3.0, "dialogue_id": "dialogue_volunteer_intro", "color": Color(0.6, 0.45, 0.25)},
		{"npc_id": "npc_elder", "name": "Elder — Haji Karim", "pos": Vector3(-2, 0, 9), "radius": 2.5, "dialogue_id": "", "color": Color(0.7, 0.7, 0.7)},
	]
	for definition in defs:
		var npc: Node3D = NPC_SCENE.instantiate() as Node3D
		npc.position = definition["pos"]
		npc.set("npc_id", definition["npc_id"])
		npc.set("display_name", definition["name"])
		npc.set("dialogue_id", definition["dialogue_id"])
		npc.set("wander_radius", definition["radius"])
		npc.set("body_color", definition["color"])
		if str(definition["dialogue_id"]) != "":
			npc.set("prompt_text", tr("hud_prompt_talk"))
		add_child(npc)
