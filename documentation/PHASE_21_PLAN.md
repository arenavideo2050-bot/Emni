# Phase 21 — the river, the garage, the dial and the shutter

Four follow-ups from the Phase 20 report, built in one pass on top of
`c69e9fd`. Every one of them is something the player can touch: a ferry that
carries crates and draws a launch, cars that stay bought, a radio in the car
and a camera in the pocket.

## 21a — the ferry and the launch on the water

`scripts/vehicles/ferry.gd` — `class_name FerryBoat extends RowBoat`.

* Same water physics as the camp boat, but a long deck, a stern wheelhouse, a
  mast lantern and **4** cargo slots (`MAX_CARGO`).
* `load_cargo("medicine" | "rice" | "fuel")` puts a crate mesh on the deck and
  counts it; `cargo()`, `cargo_count()`, `is_full()`, `get_prompt()` read it
  back. Unknown kinds are refused.
* `FERRY_SPEED 4.6`, `acceleration 1.9`, `steer_rate 0.65`, `max_health 700` —
  heavy, slow, hard to turn. `interact_distance 4.2` so it can be boarded from
  the landing.
* It **leaves the `boat_1971` group**, so the camp boat and its cutscene are
  untouched; the ferry is in `ferry`.
* `world_builder.gd` spawns it at `(10, 0.16, −38.2)` in `_post_build()` —
  beside the Phase 20 jetty at `(8, 0.5, −39.4)`.

`scripts/vehicles/patrol_boat.gd` — `class_name PatrolBoat extends RowBoat`.

* No driver: `chase_target` is enough. It steers at the bearing, throttles up
  when the gap is wide and eases to `0.35` inside `FIRE_RANGE` so it does not
  ram.
* Inside `FIRE_RANGE 9.0` it puts `HULL_DAMAGE 7.0` into the target's hull
  every `FIRE_PERIOD 1.8` s (`take_damage`), with its searchlight swinging.
* `PursuitDirector` grows a water branch: `WATER_PATROL_LEVEL 1`,
  `WATER_PATROL_MAX 2`, `WATER_SPAWN 19.0`, `WATER_RESPAWN 4.0`. While the
  player is in any `RowBoat` and the heat is up, launches appear 19 m to either
  side (clamped into the river strip); `clear()` and leaving the water despawn
  them. `water_patrol_count()` is exposed for the tests.

## 21b — cars that stay bought

* `SaveSystem`: `owned_vehicles()`, `own_vehicle(spec)`, `has_owned_vehicle(id)`,
  `forget_vehicle(id)`; `progress.owned_vehicles` starts as `[]`. A spec is
  `{id, kind, color:[r,g,b], max_speed, health, upgrades:[…]}`.
* `scripts/vehicles/owned_garage.gd` — `class_name OwnedGarage`.
  `spec_of(vehicle, id)`, `park(vehicle, requested_id = "")` (3 bays,
  `MAX_BAYS`), `respawn()`, `forget(id)`, `parked_count()`, `bay_position(i)`,
  and the static `repair_price(vehicle)` = `ceil(missing_hp × 0.7)`.
  Cars are rebuilt on the apron (`BAY_ORIGIN (−16, 0, 11.5)`, spacing 3.2 m)
  every time a chapter loads, in group `owned_car`.
* `car_dealer.gd::_spawn_car()` now returns the car and `interact()` parks it
  in the garage, so a purchase is in the save before the cut to the next
  chapter.

## 21c — sound, sliders and the dial

* `AudioManager`: `set_bus_volume_linear(bus, 0..1)`, `bus_volume_linear(bus)`
  (0 below the mute threshold, clamped to 1) and `apply_saved_volumes()`, called
  from `game.gd::_ready()` so last session's sliders are already in force.
* Settings gain `master_volume 0.9`, `music_volume 0.65`, `sfx_volume 0.9`
  (the old `*_volume_db` keys stay for compatibility).
* `scenes/ui/pause_menu.tscn` + `pause_menu.gd`: three labelled sliders
  (Master / Music / Effects), each writing `SaveSystem.set_setting(...)` and
  `AudioManager.set_bus_volume_linear(...)` on `value_changed`.
* `scripts/systems/radio_station.gd` — `class_name RadioStation`. A station is
  `{name, track}`; `STATIONS` gives every chapter a dial (1952 one station,
  1969/1970/1971/2024 two). **R** behind the wheel calls `tune_next()`, which
  starts the track, toasts the name and holds `MANUAL_TIME 40` s of override —
  `game.gd::_update_music_for_heat()` returns early while the override runs, so
  heat cannot steal the player's station back.

## 21d — photo mode

* `scripts/systems/photo_mode.gd` — `class_name PhotoMode`. **F2** toggles:
  player input locks, `HUD.set_photo_hidden(true)` clears the interface, the
  camera joins group `camera` and takes `photo_mode`, the arm pulls back to
  9 m. **Left click** writes `user://photos/photo_NNN.png` (capped at 500);
  `photo_count()` counts the folder, `capture()` returns `false` in headless
  CI instead of crashing.
* `third_person_camera.gd`: `photo_mode` stops the drive easing and widens the
  frame; `hud.gd` gains `set_photo_hidden()`.

## Input and text

* New actions: `radio` (R) and `photo` (F2) in `project.godot`.
* 10 new localization keys per locale (401 each): ferry prompts, patrol-boat
  warning, radio station, photo hint/saved, and the three sound labels.

## Verification

* `tests/run_tests.gd`: `_test_ferry_and_patrol_boat`, `_test_owned_vehicles`,
  `_test_radio_stations`, `_test_audio_volumes`, `_test_photo_mode`.
* `tests/playthrough.gd`: `_check_ferry` (board, load, row, draw a launch,
  clear it), `_check_owned_cars` (buy → saved → parked → repair price rises),
  `_check_radio` (dial turns, holds against heat), `_check_photo_mode` (HUD
  hides, camera frames, HUD returns).
* `tests/check_structure.py` also requires the five new scripts.

## Verified

Green on `8da66f4` (`test` and `web`): **89 scripts, 0 failures**, **689 unit
checks**, **PLAYTHROUGH: 0 failures** with all 31 missions (including
`mission_1971_08` / `_09`), **PACK CHECK: 0 missing**, 401 localization keys
per locale, 25 archive records.
