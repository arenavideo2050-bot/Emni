# Phase 24 — walk-in interiors, the heist, traffic rules and pad support

Four follow-ups from the Phase 23 report. The first one is the one the player
has been asking for since 1952: a door that opens.

## 24a — walk-in interiors (`scripts/world/interior_builder.gd`, `scripts/world/building_door.gd`)

* Two doors stand on every street: the **tea stall** and the **shop-house**
  (`place_teahouse`, `place_shop`). Walk up, press **E**, and the player is put
  inside a real room.
* Rooms are baked once, far from the city, at `ORIGIN (150, 0, 0)` plus
  `ROOM_SPACING 16 m` per kind, so they never touch the streets or the bake.
  Each room is `ROOM (10, 3.4, 8)`: floor, four walls, a lintel over the doorway,
  a ceiling, one `OmniLight3D` and furniture — a counter, three shelves and a
  table in the tea stall, a counter and goods shelves in the shop.
* `InteriorBuilder` (group `interior_builder`) owns the state:
  `enter(player, kind, return_position)`, `exit_room(player)`, `is_inside()`,
  `current_kind()`, `return_position()`, `room_count()`. The pavement position
  the player came from is remembered, so stepping out puts them back in front of
  the door they used.
* Every door is a `BuildingDoor` (groups `interactable` + `building_door`) with
  the same `get_prompt()` / `interact(player)` contract as every other
  interactable, so **E** needed no special case. The doors inside the rooms use
  `EXIT_KIND "exit"` and do the opposite.
* Two HUD toasts (`hud_interior_enter`, `hud_interior_leave`) and the door
  sound (`AudioManager.play_door()`).

## 24b — the heist (`scripts/systems/heist_safe.gd`, `data/missions/mission_2024_06.json`)

* A green **safe** waits in the clock-tower yard in 2024 (`HeistSafe`, group
  `heist_safe`, `TARGET_ID "heist_safe"`). Press **E** and the lock takes
  `CRACK_TIME 3.0 s` of work — the prompt counts the seconds down, the model is
  the same the whole time, and a second press is ignored while the work is going.
* When it opens it calls `MissionSystem.notify_interact("heist_safe")`,
  raises the heat by one and tells the player the police are coming. That is the
  whole point: the job is the escape.
* **`mission_2024_06` — "The Clock-Tower Yard"**: `reach` the yard →
  `interact` with the safe → `escape` for 12 s → `reach` the getaway car by the
  tea stall. It pays ৳900 and an archive record (`document_2024_heist`), and it
  is chained after `mission_2024_05`, so the 2024 chapter now runs six missions.

## 24c — traffic rules (`scripts/vehicles/vehicle.gd`)

* Autopilot traffic now reads the light: inside `SIGNAL_STOP_RANGE 9 m` of a red
  `traffic_signal` the car brakes to a stop (`brake * 1.8`), and pulls away
  again when it goes green. Before this, the light only fined the *player*.
* The driver honks: when the player is inside `HONK_RANGE 4.5 m`, on a
  `HONK_COOLDOWN 7 s`, `AudioManager.play_horn()` — impatient, not a siren.
* `honk_count()` is public so the playthrough can watch it happen.

## 24d — pad and touch for the new verbs (`scripts/core/input_manager.gd`, `scenes/ui/touch_controls.tscn`)

* The 2024-era verbs now exist on a gamepad, registered at runtime in
  `_add_joy_button` / `_add_joy_axis`: **X** attack, **LB** block, **A**
  interact, **Y** jump, **B** cover, **Back** phone, **RB** handbrake, **Start**
  pause, left stick to move.
* On a touchscreen there are two new buttons, **COVER** and **PHONE**
  (`touch_cover`, `touch_phone`), writing `InputManager.cover_pressed` /
  `phone_pressed`. `CoverSystem._process` and `PhoneUI._process` drain those
  flags with `consume_cover()` / `consume_phone()`, and the handbrake reads
  `InputManager.handbrake_held`, so touch, pad and keyboard reach exactly the
  same code.

## Wiring

* `scenes/main/game.tscn` gains an `Interiors` node (`interior_builder.gd`),
  `scripts/main/game.gd` binds it to the player next to `cover.bind(player)`.
* `WorldBuilder._post_build()` places the doors (after the bake, like every
  other interactive prop) and, in 2024 only, the yard safe.
* Localisation: 20 new keys in both `localization/en.csv` and
  `localization/bn.csv` (462 keys each).
* Tests: four new unit suites (`_test_interiors`, `_test_interior_doors`,
  `_test_heist_safe`, `_test_traffic_rules`, plus `_test_pad_and_touch`),
  three playthrough checks (`_check_interiors`, `_check_traffic_rules`,
  `_check_heist`), and Phase 24 gates in `tests/check_structure.py`.

## Verified (CI)

Green on `b698391` (`test` + `web`):

| what | result |
|---|---|
| scripts loaded | **98 files, 0 failures** |
| unit checks | **871 passed** (5 new Phase 24 suites) |
| playthrough | **0 failures**, all **32 missions** across five chapters |
| pack check | **0 missing** |
| locale keys | **462** per locale (en + bn) |
| archive records | **26** (the heist report is the new one) |
| web smoke | PC + phone (tall and wide) in Chromium, 0 console errors |

Two fixes went in on the way: `vehicle.gd` could not use `signal` as a variable
name (reserved word) and the playthrough had to ask the door group again after
a room was built, plus an already-open safe now still answers the mission.
