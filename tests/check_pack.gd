extends SceneTree
## Run against an exported pack (not the project folder):
##   godot --headless --main-pack game.pck -s /path/to/check_pack.gd


func _init() -> void:
	var missing: Array = []
	var required: Array = [
		"res://data/chapters/chapter_1952.json", "res://data/chapters/chapter_1969.json",
		"res://data/chapters/chapter_1970.json",
		"res://data/chapters/chapter_1971.json",
		"res://data/chapters/chapter_2024.json",
		"res://data/missions/mission_01.json", "res://data/dialogues/dialogue_abdul_intro.json",
		"res://data/characters/student_01.json", "res://data/cutscenes/cutscene_1971_victory.json",
		"res://data/documents/document_notice_1952.json",
		"res://data/historical_events/event_1952_02_21.json",
		"res://scripts/systems/metro_station.gd",
		"res://scripts/systems/delivery_job.gd",
		"res://scripts/systems/blackout_drill.gd",
		"res://localization/bn.csv", "res://localization/en.csv",
	]
	for path in required:
		if not FileAccess.file_exists(path):
			missing.append(path)
	for path in ["res://assets/audio/dialogue/abdul_line_1.wav", "res://assets/fonts/NotoSansBengali.ttf",
			"res://assets/audio/music/election_1970.wav",
			"res://assets/audio/music/city_2024.wav", "res://assets/audio/music/chase_theme.wav"]:
		if not ResourceLoader.exists(path):
			missing.append(path)
	for path in missing:
		printerr("FAIL: missing from pack " + str(path))
	print("PACK CHECK: %d missing" % missing.size())
	quit(1 if missing.size() > 0 else 0)
