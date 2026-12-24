class_name MissionMarker
extends Node3D
## Floating objective marker: gold beam + "!" label. The game moves
## it to each mission stage's marker_position.

@onready var label: Label3D = $Label

var _time: float = 0.0


func _ready() -> void:
	add_to_group("mission_marker")


func _process(delta: float) -> void:
	_time += delta
	if is_instance_valid(label):
		label.position.y = 6.2 + sin(_time * 2.0) * 0.25
