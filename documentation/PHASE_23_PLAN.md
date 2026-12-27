# Phase 23 — cover, machines, wet roads and five protagonists

Four follow-ups from the Phase 22 report, all of them things the player
touches with their hands.

## 23a — cover (`scripts/player/cover_system.gd`)

* **C** on foot next to something solid: eight rays at chest height look for a
  wall inside `COVER_RANGE 2.6 m`; the player turns to face it and is "in
  cover". Walk more than `LEAVE_DISTANCE 1.6 m` away or press C again and it
  is gone.
* Tucked in, incoming fire is multiplied by `COVER_MULTIPLIER 0.3`. Firing
  exposes the player for `PEEK_TIME 1.2 s` (the HUD switches from **IN COVER**
  to **EXPOSED**), which is the whole trade: shoot, or stay safe.
* `PlayerCombat.damage_multiplier()` asks the cover system before the guard, so
  a wall beats a block, and `CombatSystem.damage_player()` needed no change at
  all — the existing multiplier hook already carried it.

## 23b — six kinds of machine (`vehicle.gd`, `scripts/vehicles/showroom.gd`)

`KIND_STATS` gives every body its own personality, and `apply_kind()` writes it
onto the node before it enters the tree:

| kind | speed | accel | steer | health |
|---|---|---|---|---|
| bike | 20.0 | 11.0 | 2.6 | 55 |
| jeep | 15.0 | 7.5 | 1.4 | 220 |
| car | 13.0 | 8.0 | 1.7 | 120 |
| truck | 11.0 | 4.0 | 1.05 | 420 |
| cng | 9.5 | 4.5 | 2.0 | 95 |
| rickshaw | 7.0 | 5.0 | 2.2 | 70 |

* New models: a two-wheel **bike** (thin frame, handlebars, rider seat), a green
  **CNG** three-wheeler (canopy, one front wheel, mesh doors) and a **truck**
  (tall cab, flatbed, six wheels). Each gets its own collision box.
* `Showroom` parks one of each on three pads (`PAD_ORIGIN (19, 0.45, 11)`,
  3.4 m apart) every time a chapter loads, in group `showroom_vehicle`, and
  answers `vehicle_of_kind()` for the tests.

## 23c — wet roads

* `WeatherSystem.GRIP`: clear 1.0, overcast 0.96, rain 0.74, storm 0.62;
  `grip_factor()` is what the cars read.
* `DriveableVehicle.road_grip()` multiplies the steering grip, so the same
  input turns less in the rain, and the handbrake bites at a lower speed.
* When it rains the ground plane (now named `GroundPlane`, group
  `ground_plane`) goes from roughness 1.0 / metallic 0 to roughness 0.22 /
  metallic 0.28 with a cool tint — cheap, and the street reads as wet from the
  chase camera.

## 23d — five protagonists

`CharacterSystem.PROFILES` gives every playable character a kit and a station:

| character | weapon | rounds | station | role |
|---|---|---|---|---|
| `student_01` | fists | — | 0 | Student |
| `student_2024` | pistol | 14 | 1 | Runner |
| `fighter_01` | rifle | 20 | 1 | Fighter |
| `refugee_01` | fists | — | 0 | Refugee |
| `rickshaw_01` | fists | — | 0 | Driver |

Switching (`switch_character`) now changes what is in your hands, which station
your radio opens on and the role line under the HUD name — on top of the
walking speed and colour the data files already carried. `RadioStation` gained
`select_station()` and the `radio` group for that.

## Input and text

New action: `cover` (C). Seven new localization keys per locale (IN COVER,
EXPOSED, and the five role lines).

## Verification

* Unit: `_test_cover_system`, `_test_vehicle_kinds`, `_test_wet_roads`,
  `_test_character_profiles`.
* Playthrough: `_check_characters` (fighter carries a rifle, opens his station,
  switch back restores the kit), `_check_cover` (a spawned wall soaks 70 % of a
  20-point hit, exposing returns full damage), `_check_showroom` (three machines,
  bike faster, truck tougher, the CNG drives), `_check_wet_roads` (dry road has
  grip and roughness 1.0; a storm takes grip below 0.7 and shines the ground;
  it dries again).
* `tests/check_structure.py` requires the two new scripts.

## Verified

Green on `c13cb1e` (`test` and `web`): **95 scripts, 0 failures**, **817 unit
checks**, **PLAYTHROUGH: 0 failures** with all 31 missions, **PACK CHECK: 0
missing**, 443 localization keys per locale, 25 archive records.
