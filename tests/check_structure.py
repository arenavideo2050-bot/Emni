#!/usr/bin/env python3
"""Static Phase 1 structure check — runs without Godot installed.

Validates: required files exist, all JSON data files parse, localization
CSVs have the same keys, project.godot references real files, and every
GDScript file is at least syntactically balanced (tabs/parens sanity).

Usage:  python3 tests/check_structure.py
"""

import csv
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

REQUIRED_FILES = [
    "project.godot",
    "icon.svg",
    "default_bus_layout.tres",
    "export_presets.cfg",
    ".gitignore",
    "scripts/core/save_system.gd",
    "scripts/core/input_manager.gd",
    "scripts/core/audio_manager.gd",
    "scripts/core/chapter_manager.gd",
    "scripts/core/ui_manager.gd",
    "scripts/systems/dialogue_system.gd",
    "scripts/missions/mission_system.gd",
    "scripts/player/character_system.gd",
    "scripts/systems/historical_archive.gd",
    "scripts/player/player_controller.gd",
    "scripts/camera/third_person_camera.gd",
    "scripts/systems/world_builder.gd",
    "scripts/systems/interactable.gd",
    "scripts/systems/notice_board.gd",
    "scripts/systems/memorial_spot.gd",
    "scripts/systems/mission_marker.gd",
    "scripts/systems/info_point.gd",
    "scripts/systems/cutscene_player.gd",
    "scripts/npc/npc.gd",
    "scripts/main/game.gd",
    "scripts/main/main_menu.gd",
    "scripts/ui/hud.gd",
    "scripts/ui/radar.gd",
    "scripts/combat/combat_system.gd",
    "scripts/combat/enemy_fighter.gd",
    "scripts/combat/combat_director.gd",
    "scripts/combat/weapon_pickup.gd",
    "scripts/vehicles/vehicle.gd",
    "scripts/vehicles/traffic_director.gd",
    "scripts/vehicles/pursuit_vehicle.gd",
    "scripts/vehicles/spray_garage.gd",
    "scripts/vehicles/patrol_helicopter.gd",
    "scripts/vehicles/car_dealer.gd",
    "scripts/vehicles/fare_stand.gd",
    "scripts/systems/tea_stall.gd",
    "scripts/systems/safehouse.gd",
    "scripts/vehicles/police_checkpost.gd",
    "scripts/systems/job_board.gd",
    "scripts/systems/time_of_day.gd",
    "scripts/systems/blackout_drill.gd",
    "scripts/npc/patrol_squad.gd",
    "scripts/vehicles/chop_shop.gd",
    "scripts/systems/metro_station.gd",
    "scripts/systems/rickshaw_ride.gd",
    "scripts/systems/delivery_job.gd",
    "scripts/vehicles/car_theft.gd",
    "scripts/systems/city_police.gd",
    "scripts/vehicles/boat.gd",
    "scripts/systems/traffic_signal.gd",
    "scripts/systems/bus_stop.gd",
    "scripts/systems/signal_fire.gd",
    "scripts/vehicles/ferry.gd",
    "scripts/vehicles/patrol_boat.gd",
    "scripts/vehicles/owned_garage.gd",
    "scripts/systems/radio_station.gd",
    "scripts/systems/photo_mode.gd",
    "scripts/systems/weather_system.gd",
    "scripts/systems/ambient_life.gd",
    "scripts/ui/phone_ui.gd",
    "scenes/ui/phone.tscn",
    "scripts/player/cover_system.gd",
    "scripts/vehicles/showroom.gd",
    "scripts/world/interior_builder.gd",
    "scripts/world/building_door.gd",
    "scripts/systems/heist_safe.gd",
    "data/missions/mission_2024_06.json",
    "data/documents/document_2024_heist.json",
    "documentation/PHASE_24_PLAN.md",
    "documentation/PHASE_25_PLAN.md",
    "documentation/PHASE_26_PLAN.md",
    "scripts/world/pedestrian_crossing.gd",
    "scenes/vehicles/patrol_helicopter.tscn",
    "scripts/combat/pursuit_director.gd",
    "scripts/player/player_combat.gd",
    "scenes/combat/enemy_fighter.tscn",
    "scenes/combat/weapon_pickup.tscn",
    "scenes/vehicles/vehicle.tscn",
    "scenes/vehicles/pursuit_vehicle.tscn",
    "scripts/ui/touch_controls.gd",
    "scripts/ui/virtual_joystick.gd",
    "scripts/utilities/character_rig.gd",
    "assets/textures/menu_background.jpg",
    "documentation/PHASE_5_PLAN.md",
    "documentation/PHASE_8_PLAN.md",
    "documentation/PHASE_9_PLAN.md",
    "documentation/PHASE_10_PLAN.md",
    "assets/audio/dialogue/abdul_line_1.wav",
    "assets/audio/dialogue/abdul_line_2.wav",
    "assets/audio/dialogue/abdul_line_3a.wav",
    "assets/audio/dialogue/abdul_line_3b.wav",
    "assets/audio/dialogue/abdul_line_4.wav",
    "assets/audio/dialogue/rafiq_line_1.wav",
    "assets/audio/dialogue/rafiq_line_2.wav",
    "assets/audio/dialogue/rafiq_line_3.wav",
    "assets/audio/dialogue/rafiq_line_4.wav",
    "assets/audio/dialogue/ayesha_line_1.wav",
    "assets/audio/dialogue/ayesha_line_2.wav",
    "assets/audio/dialogue/ayesha_line_3.wav",
    "assets/audio/dialogue/ayesha_line_4.wav",
    "assets/audio/dialogue/rahim_line_1.wav",
    "assets/audio/dialogue/rahim_line_2.wav",
    "assets/audio/dialogue/rahim_line_3.wav",
    "assets/audio/dialogue/rahim_line_4.wav",
    "assets/audio/dialogue/begum_line_1.wav",
    "assets/audio/dialogue/begum_line_2.wav",
    "assets/audio/dialogue/begum_line_3.wav",
    "assets/audio/dialogue/begum_line_4.wav",
    "assets/audio/dialogue/kaloo_line_1.wav",
    "assets/audio/dialogue/kaloo_line_2.wav",
    "assets/audio/dialogue/kaloo_line_3.wav",
    "assets/audio/dialogue/fatema_line_1.wav",
    "assets/audio/dialogue/fatema_line_2.wav",
    "assets/audio/dialogue/fatema_line_3.wav",
    "scripts/ui/pause_menu.gd",
    "scripts/ui/dialogue_ui.gd",
    "scripts/ui/archive_ui.gd",
    "scenes/main/main_menu.tscn",
    "scenes/main/game.tscn",
    "scenes/player/player.tscn",
    "scenes/npc/npc.tscn",
    "scenes/systems/mission_marker.tscn",
    "scenes/ui/hud.tscn",
    "scenes/ui/touch_controls.tscn",
    "scenes/ui/pause_menu.tscn",
    "scenes/ui/dialogue_ui.tscn",
    "scenes/ui/archive_ui.tscn",
    "data/chapters/chapter_1952.json",
    "data/chapters/chapter_1969.json",
    "data/chapters/chapter_1970.json",
    "data/chapters/chapter_1971.json",
    "data/chapters/chapter_2024.json",
    "data/chapters/chapter_2024.json",
    "data/characters/student_01.json",
    "data/characters/student_2024.json",
    "data/characters/rickshaw_01.json",
    "data/characters/fighter_01.json",
    "data/characters/refugee_01.json",
    "data/dialogues/dialogue_abdul_intro.json",
    "data/dialogues/dialogue_rahim_intro.json",
    "data/dialogues/dialogue_begum_intro.json",
    "data/dialogues/dialogue_kaloo_intro.json",
    "data/dialogues/dialogue_fatema_intro.json",
    "data/dialogues/dialogue_rafiq_intro.json",
    "data/dialogues/dialogue_ayesha_intro.json",
    "data/dialogues/dialogue_volunteer_intro.json",
    "data/cutscenes/cutscene_1952_21_february.json",
    "data/cutscenes/cutscene_1971_victory.json",
    "data/cutscenes/cutscene_1971_river.json",
    "data/cutscenes/cutscene_1971_signal.json",
    "data/documents/document_notice_1952.json",
    "data/documents/document_student_letter_1952.json",
    "data/documents/document_teacher_diary_1952.json",
    "data/documents/document_21_february_1952.json",
    "data/documents/document_1971_searchlight.json",
    "data/documents/document_1971_ration.json",
    "data/documents/document_1971_radio.json",
    "data/documents/document_1971_blackout.json",
    "data/documents/document_1971_river.json",
    "data/documents/document_1971_far_bank.json",
    "data/documents/document_1971_signal.json",
    "data/documents/document_1971_ferry.json",
    "data/documents/document_1971_ayesha.json",
    "data/documents/document_1971_victory.json",
    "data/historical_events/event_1952_02_21.json",
    "localization/bn.csv",
    "localization/en.csv",
    "tests/run_tests.gd",
    "documentation/ARCHITECTURE.md",
    "documentation/PHASE_1_PLAN.md",
    "documentation/PHASE_2_PLAN.md",
    "documentation/AGENT_RULES.md",
    "README.md",
]

failures = []


def check(condition, label):
    if not condition:
        failures.append(label)
        print(f"FAIL: {label}")
    return condition


# 1. Required files
for rel in REQUIRED_FILES:
    check((ROOT / rel).is_file(), f"missing file: {rel}")

# 2. Mission files + JSON validity
for i in range(1, 6):
    path = ROOT / f"data/missions/mission_{i:02d}.json"
    check(path.is_file(), f"missing file: {path.relative_to(ROOT)}")
    if path.is_file():
        try:
            json.loads(path.read_text(encoding="utf-8"))
        except json.JSONDecodeError as e:
            failures.append(f"invalid JSON: {path} ({e})")
            print(f"FAIL: invalid JSON: {path} ({e})")

for rel in [
    "data/chapters/chapter_1952.json",
    "data/chapters/chapter_1969.json",
    "data/chapters/chapter_1970.json",
    "data/chapters/chapter_1971.json",
    "data/chapters/chapter_2024.json",
    "data/characters/student_01.json",
    "data/characters/student_2024.json",
    "data/characters/rickshaw_01.json",
    "data/characters/fighter_01.json",
    "data/characters/refugee_01.json",
    "data/dialogues/dialogue_abdul_intro.json",
    "data/dialogues/dialogue_rahim_intro.json",
    "data/dialogues/dialogue_begum_intro.json",
    "data/dialogues/dialogue_kaloo_intro.json",
    "data/dialogues/dialogue_fatema_intro.json",
    "data/dialogues/dialogue_rafiq_intro.json",
    "data/dialogues/dialogue_ayesha_intro.json",
    "data/dialogues/dialogue_volunteer_intro.json",
    "data/cutscenes/cutscene_1952_21_february.json",
    "data/cutscenes/cutscene_1971_victory.json",
    "data/documents/document_notice_1952.json",
    "data/documents/document_student_letter_1952.json",
    "data/documents/document_teacher_diary_1952.json",
    "data/documents/document_21_february_1952.json",
    "data/documents/document_1971_searchlight.json",
    "data/documents/document_1971_ration.json",
    "data/documents/document_1971_radio.json",
    "data/documents/document_1971_ayesha.json",
    "data/documents/document_1971_victory.json",
    "data/historical_events/event_1952_02_21.json",
]:
    path = ROOT / rel
    if path.is_file():
        try:
            json.loads(path.read_text(encoding="utf-8"))
        except json.JSONDecodeError as e:
            failures.append(f"invalid JSON: {rel} ({e})")
            print(f"FAIL: invalid JSON: {rel} ({e})")

# 2a2. A chapter's missions form the chain the chapter lists, in order.
for chapter_path in sorted((ROOT / "data/chapters").glob("*.json")):
    try:
        chapter = json.loads(chapter_path.read_text(encoding="utf-8"))
    except json.JSONDecodeError:
        continue
    listed = chapter.get("missions", [])
    for index, mission_id in enumerate(listed):
        path = ROOT / "data" / "missions" / f"{mission_id}.json"
        if not path.is_file():
            continue
        try:
            mission = json.loads(path.read_text(encoding="utf-8"))
        except json.JSONDecodeError:
            continue
        expected = listed[index + 1] if index + 1 < len(listed) else None
        check(mission.get("next_mission") == expected,
              f"{mission_id} chains to {expected} (has {mission.get('next_mission')})")

# 2b. Combat mission stages carry the data CombatDirector needs.
# 2a. Every chapter's missions and historical events exist.
for chapter_path in sorted((ROOT / "data/chapters").glob("*.json")):
    try:
        chapter = json.loads(chapter_path.read_text(encoding="utf-8"))
    except json.JSONDecodeError:
        continue
    for mission_id in chapter.get("missions", []):
        check((ROOT / "data" / "missions" / f"{mission_id}.json").is_file(),
              f"{chapter_path.name} mission {mission_id} exists")
    for event_id in chapter.get("historical_events", []):
        check((ROOT / "data" / "historical_events" / f"{event_id}.json").is_file(),
              f"{chapter_path.name} event {event_id} exists")
    intro = chapter.get("intro_cutscene", "")
    if intro:
        check((ROOT / "data" / "cutscenes" / f"{intro}.json").is_file(),
              f"{chapter_path.name} intro cutscene {intro} exists")

for mission_path in sorted((ROOT / "data/missions").glob("*.json")):
    try:
        mission = json.loads(mission_path.read_text(encoding="utf-8"))
    except json.JSONDecodeError:
        continue
    for stage in mission.get("stages", []):
        if stage.get("type") not in ("eliminate", "survive"):
            continue
        label = f"{mission_path.name} {stage.get('type')} stage"
        check(bool(stage.get("encounter_id")), f"{label} has encounter_id")
        check(bool(stage.get("enemy_type")), f"{label} has enemy_type")
        points = stage.get("spawn_points")
        check(isinstance(points, list) and len(points) > 0, f"{label} has spawn_points")
        if stage.get("type") == "eliminate":
            check(int(stage.get("count", 0)) > 0, f"{label} has a positive count")
        else:
            check(float(stage.get("duration", 0.0)) > 0.0, f"{label} has a positive duration")

# 2c. Escape stages carry a duration and a wanted level.
for mission_path in sorted((ROOT / "data" / "missions").glob("*.json")):
    try:
        mission = json.loads(mission_path.read_text(encoding="utf-8"))
    except json.JSONDecodeError:
        continue
    for stage in mission.get("stages", []):
        if stage.get("type") != "escape":
            continue
        label = f"{mission_path.name} escape stage"
        check(float(stage.get("duration", 0.0)) > 0.0, f"{label} has a positive duration")
        check(1 <= int(stage.get("wanted", 0)) <= 3, f"{label} wants 1-3 stars")

# 3. Localization keys match between languages
def csv_keys(path):
    with path.open(encoding="utf-8", newline="") as f:
        rows = list(csv.reader(f))
    return {row[0] for row in rows[1:] if row}

bn = csv_keys(ROOT / "localization/bn.csv")
en = csv_keys(ROOT / "localization/en.csv")
check(bn == en, f"localization key mismatch: bn-only={bn - en}, en-only={en - bn}")
check(len(en) >= 15, f"expected at least 15 localization keys, got {len(en)}")

# 4. project.godot points at real files
project = (ROOT / "project.godot").read_text(encoding="utf-8")
for rel in [
    "scenes/main/main_menu.tscn",
    "scripts/core/save_system.gd",
    "scripts/core/input_manager.gd",
    "scripts/core/audio_manager.gd",
    "scripts/core/chapter_manager.gd",
    "scripts/core/ui_manager.gd",
    "scripts/systems/dialogue_system.gd",
    "scripts/missions/mission_system.gd",
    "scripts/player/character_system.gd",
    "scripts/systems/historical_archive.gd",
    "scripts/combat/combat_system.gd",
    "default_bus_layout.tres",
    "icon.svg",
]:
    check(f'res://{rel}' in project, f"project.godot does not reference {rel}")

# 4b. Translations load at runtime via TranslationLoader (not the
# editor CSV importer, which is unreliable in headless CI).
loader = (ROOT / "scripts/core/translation_loader.gd").read_text(encoding="utf-8")
check("res://localization/bn.csv" in loader, "translation_loader.gd does not load bn.csv")
check("res://localization/en.csv" in loader, "translation_loader.gd does not load en.csv")
check("TranslationLoader.load_all()" in (ROOT / "scripts/core/save_system.gd").read_text(encoding="utf-8"),
      "SaveSystem._ready does not call TranslationLoader.load_all()")

# 5. GDScript sanity: no empty files, balanced parentheses per file
for script in ROOT.rglob("*.gd"):
    text = script.read_text(encoding="utf-8")
    check(len(text.strip()) > 0, f"empty script: {script.relative_to(ROOT)}")
    check(text.count("(") == text.count(")"), f"unbalanced parens in {script.relative_to(ROOT)}")
    check(text.count("[") == text.count("]"), f"unbalanced brackets in {script.relative_to(ROOT)}")

# 6. Every .tscn references existing scripts/scenes
for scene in ROOT.rglob("*.tscn"):
    text = scene.read_text(encoding="utf-8")
    for line in text.splitlines():
        if 'path="res://' in line:
            target = line.split('path="res://', 1)[1].split('"', 1)[0]
            check((ROOT / target).is_file(), f"{scene.relative_to(ROOT)} references missing {target}")

# 7. Phase 24: interiors, the heist and the new input verbs.
interior = ROOT / "scripts/world/interior_builder.gd"
if interior.is_file():
    text = interior.read_text(encoding="utf-8")
    for needle in ['"teahouse"', '"shop"', "func enter(", "func exit_room(", "hud_interior_enter"]:
        check(needle in text, f"interior_builder.gd is missing {needle}")
    check('add_to_group("interior_builder")' in text,
          "interior_builder.gd does not join the interior_builder group")

door = ROOT / "scripts/world/building_door.gd"
if door.is_file():
    text = door.read_text(encoding="utf-8")
    check('add_to_group("interactable")' in text, "building_door.gd is not interactable")
    check("func get_prompt()" in text and "func interact(" in text,
          "building_door.gd does not honour the interactable contract")

world = (ROOT / "scripts/systems/world_builder.gd").read_text(encoding="utf-8")
check("_spawn_building_doors()" in world, "world_builder.gd does not place the doors")
check("_spawn_heist_safe()" in world, "world_builder.gd does not place the safe")

game_scene = (ROOT / "scenes/main/game.tscn").read_text(encoding="utf-8")
check('name="Interiors"' in game_scene, "game.tscn has no Interiors node")
check("interior_builder.gd" in game_scene, "game.tscn does not point at interior_builder.gd")
check('name="CoverButton"' in (ROOT / "scenes/ui/touch_controls.tscn").read_text(encoding="utf-8"),
      "touch controls have no cover button")
check('name="PhoneButton"' in (ROOT / "scenes/ui/touch_controls.tscn").read_text(encoding="utf-8"),
      "touch controls have no phone button")

project = (ROOT / "project.godot").read_text(encoding="utf-8")
for action in ["cover=", "phone=", "handbrake="]:
    check(action in project, f"project.godot has no {action.rstrip('=')} action")

heist = ROOT / "data/missions/mission_2024_06.json"
if heist.is_file():
    mission = json.loads(heist.read_text(encoding="utf-8"))
    types = [stage.get("type") for stage in mission.get("stages", [])]
    check("interact" in types, "the heist has no safe to crack")
    check("escape" in types, "the heist has no getaway")
    check(any(stage.get("target") == "heist_safe" for stage in mission.get("stages", [])),
          "the heist interact stage does not target the safe")

for lang in ["en", "bn"]:
    rows = list(csv.reader(open(ROOT / f"localization/{lang}.csv", encoding="utf-8")))
    keys = {row[0] for row in rows[1:] if row}
    for key in ["hud_prompt_enter", "hud_prompt_leave", "hud_interior_enter",
                "hud_interior_leave", "place_teahouse", "place_shop",
                "hud_prompt_safe", "hud_safe_open", "mission_2024_06_title",
                "mission_2024_06_obj_2", "doc_2024_heist_body", "touch_cover", "touch_phone"]:
        check(key in keys, f"{lang}.csv is missing {key}")

# 8. Phase 25: two new guns, muzzle flash and the car telling you things.
combat = ROOT / "scripts/player/player_combat.gd"
if combat.is_file():
    text = combat.read_text(encoding="utf-8")
    for needle in ['"auto_rifle"', '"shotgun"', "func _fire_spread(", "func _pellet_target(",
                   "func _muzzle_flash(", "PELLET_YAW", "FULL_DAMAGE_RANGE"]:
        check(needle in text, f"player_combat.gd is missing {needle}")
    check('"auto": true' in text, "the automatic rifle does not hold down")
    check('"pellets": 8' in text, "the shotgun does not throw a pattern")

vehicle = (ROOT / "scripts/vehicles/vehicle.gd").read_text(encoding="utf-8")
for needle in ["func update_feedback(", "func spawn_smoke_puff(", "func brake_lights_on(",
               "func model_tilt(", "_brake_lights.append("]:
    check(needle in vehicle, f"vehicle.gd is missing {needle}")

pickup = (ROOT / "scripts/combat/weapon_pickup.gd").read_text(encoding="utf-8")
check("var despawn" in pickup, "weapon_pickup.gd cannot be placed permanently")
check('"shotgun"' in pickup, "the pickup has no shotgun shape")
check('"auto_rifle"' in pickup, "the pickup has no automatic rifle shape")

world = (ROOT / "scripts/systems/world_builder.gd").read_text(encoding="utf-8")
check("_spawn_field_weapons()" in world, "world_builder.gd does not place the new guns")

for lang in ["en", "bn"]:
    rows = list(csv.reader(open(ROOT / f"localization/{lang}.csv", encoding="utf-8")))
    keys = {row[0] for row in rows[1:] if row}
    for key in ["weapon_auto_rifle", "weapon_shotgun"]:
        check(key in keys, f"{lang}.csv is missing {key}")

# 9. Phase 26: lanes, queues, overtaking and the zebra crossing.
traffic = (ROOT / "scripts/vehicles/vehicle.gd").read_text(encoding="utf-8")
for needle in ["LANE_OFFSET", "QUEUE_GAP", "OVERTAKE_SECONDS", "CROSSING_RANGE",
               "func lane_offset(", "func is_overtaking(", "func yield_reason(",
               "func _car_ahead(", "func _crossing_blocked("]:
    check(needle in traffic, f"vehicle.gd is missing {needle}")

crossing = ROOT / "scripts/world/pedestrian_crossing.gd"
if crossing.is_file():
    text = crossing.read_text(encoding="utf-8")
    check('add_to_group("pedestrian_crossing")' in text,
          "the crossing does not join the pedestrian_crossing group")
    check("func is_occupied(" in text, "the crossing cannot be asked if it is busy")
    check("STRIPE_COUNT" in text, "the zebra has no stripes")

world = (ROOT / "scripts/systems/world_builder.gd").read_text(encoding="utf-8")
check("_spawn_pedestrian_crossing()" in world, "world_builder.gd places no zebra crossing")

if failures:
    print(f"\n{len(failures)} failure(s)")
    sys.exit(1)
print("ALL STATIC CHECKS PASSED")
