class_name FerryBoat
extends RowBoat
## FerryBoat — the big country boat at the far-bank landing (Phase 21).
##
## Same water physics as `RowBoat`, but this one is a working ferry: a longer
## hull, a plank deck, crates that can be loaded onto it, and a second lantern
## for the night runs. It is slower than the camp boat and it does not turn
## well, which is the point — the ferry run is the crossing, not a race.
##
## Cargo is a plain list of ids: `load_cargo("medicine")` twice gives two
## crates in the deck mesh, and `cargo()` is what a mission or a test reads.

const MAX_CARGO := 4
const FERRY_SPEED := 4.6
const CARGO_COLORS := {
	"medicine": Color(0.78, 0.74, 0.62),
	"rice": Color(0.72, 0.62, 0.42),
	"fuel": Color(0.42, 0.44, 0.38),
}

var _cargo: Array[String] = []
var _crates: Array = []


func _ready() -> void:
	super()
	# A ferry is heavier and slower than the boat it inherits.
	max_speed = FERRY_SPEED
	acceleration = 1.9
	brake = 2.8
	steer_rate = 0.65
	max_health = 700.0
	health = max_health
	interact_distance = 4.2
	# Not the camp's boat: "boat_1971" is the one that carries the cutscene.
	remove_from_group("boat_1971")
	add_to_group("ferry")


func get_prompt() -> String:
	if not _cargo.is_empty():
		return tr("hud_prompt_ferry_loaded") % _cargo.size()
	return tr("hud_prompt_ferry")


## Load one crate. Returns false when the deck is full or the kind is unknown.
func load_cargo(kind: String = "medicine") -> bool:
	if _cargo.size() >= MAX_CARGO or not CARGO_COLORS.has(kind):
		return false
	_cargo.append(kind)
	_build_crates()
	return true


func cargo() -> Array:
	return _cargo.duplicate()


func cargo_count() -> int:
	return _cargo.size()


func is_full() -> bool:
	return _cargo.size() >= MAX_CARGO


# --- Model -------------------------------------------------------------------

func _build_shape() -> void:
	var shape_node := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if shape_node == null:
		return
	var box := BoxShape3D.new()
	box.size = Vector3(3.0, 1.0, 6.4)
	shape_node.shape = box
	shape_node.position = Vector3(0.0, 0.5, 0.0)


func _build_model() -> void:
	# Long flat hull with a raised bow, a deck and a rail down each side.
	_part(Vector3(3.0, 0.6, 6.2), Vector3(0.0, 0.3, 0.0), Color(0.34, 0.26, 0.17))
	_part(Vector3(2.4, 0.3, 1.2), Vector3(0.0, 0.6, 2.6), Color(0.38, 0.29, 0.19))
	_part(Vector3(2.4, 0.3, 1.2), Vector3(0.0, 0.6, -2.6), Color(0.38, 0.29, 0.19))
	for x in [-1.5, 1.5]:
		_part(Vector3(0.14, 0.24, 6.2), Vector3(x, 0.72, 0.0), Color(0.5, 0.4, 0.26))
	_part(Vector3(2.6, 0.1, 4.6), Vector3(0.0, 0.66, 0.0), Color(0.28, 0.21, 0.14))
	# A small wheelhouse aft and a mast with the second lantern.
	_part(Vector3(1.4, 1.1, 1.2), Vector3(0.0, 1.25, -1.8), Color(0.42, 0.34, 0.24))
	_part(Vector3(1.6, 0.12, 1.4), Vector3(0.0, 1.85, -1.8), Color(0.3, 0.24, 0.16))
	_cylinder(Vector3(0.0, 0.72, 2.2), 0.06, 1.8, Color(0.32, 0.25, 0.16))
	_part(Vector3(0.26, 0.3, 0.26), Vector3(0.0, 2.6, 2.2), Color(1.0, 0.87, 0.56))
	_build_crates()


func _build_crates() -> void:
	for crate in _crates:
		if is_instance_valid(crate):
			crate.queue_free()
	_crates.clear()
	for i in _cargo.size():
		var kind := _cargo[i]
		var color: Color = CARGO_COLORS.get(kind, Color(0.7, 0.65, 0.5))
		var crate := _part(Vector3(0.8, 0.7, 0.8),
			Vector3(-0.7 + float(i % 2) * 1.4, 1.06, -0.3 + float(i / 2) * 1.0), color)
		crate.add_to_group("ferry_cargo")
		_crates.append(crate)
