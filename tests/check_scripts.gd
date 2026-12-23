extends Node
## Loads every script and scene so parse errors surface in CI.
##   godot --headless --path . res://tests/check_scripts.tscn


func _ready() -> void:
	var failures := 0
	var total := 0
	for path in _collect("res://scripts") + _collect("res://scenes") + _collect("res://tests"):
		total += 1
		var res: Resource = load(path)
		if res == null or (res is GDScript and not (res as GDScript).can_instantiate()):
			failures += 1
			printerr("FAIL: cannot load " + path)
	print("CHECK SCRIPTS: %d files, %d failures" % [total, failures])
	get_tree().quit(1 if failures > 0 else 0)


func _collect(root: String) -> Array:
	var result: Array = []
	for file_name in DirAccess.get_files_at(root):
		if file_name.ends_with(".gd") or file_name.ends_with(".tscn"):
			result.append(root + "/" + file_name)
	for sub_dir in DirAccess.get_directories_at(root):
		result.append_array(_collect(root + "/" + sub_dir))
	return result
