# Phase 25 — the automatic rifle, the shotgun, and a car that tells you things

The weapons the game has been carrying in `WEAPONS` since Phase 8 were two
single-shot guns. Phase 25 gives the player one gun that holds down and one
that throws a wall of pellets, adds the flash at the muzzle, and makes the car
say what it is doing with its body and its lamps.

## 25a — the automatic rifle (`scripts/player/player_combat.gd`)

* `WEAPONS["auto_rifle"]`: `damage 15.0`, `cooldown 0.11`, `range 40.0`,
  `auto true`, `spread 1.4°`, `recoil 0.12`. Weaker per round than the rifle
  (`26.0`), but it fires five times as fast.
* `_process` now does two things with the attack button: a press fires one
  shot, and *holding* it with an automatic weapon keeps firing as fast as the
  cooldown allows (`_weapon_is_auto()`, `_is_attack_held()`). The touch button
  stays a tap — you cannot hold a phone button down the way you hold a trigger.
* Its 1.4° spread keeps it honest at range without making it a laser.

## 25b — the shotgun (`_fire_spread`)

* `WEAPONS["shotgun"]`: `damage 8.5` per pellet, `pellets 8`, `spread 7.0°`,
  `cooldown 0.9`, `range 16.0`, `falloff 0.45`, `recoil 0.5`.
* One press is one shell: eight rays are walked over a **fixed** pattern
  (`PELLET_YAW [-1.0, 1.0, -0.55, 0.55, -0.85, 0.85, -0.25, 0.25]`), each ray
  looks for its own hostile inside a 20° cone with a clear line
  (`_pellet_target`), and every pellet that finds one does damage scaled by
  distance: full inside `FULL_DAMAGE_RANGE 6 m`, down to `falloff 0.45` at the
  edge of range. Close up a single shell can be worth 68 damage; across the
  street it is not worth the noise.
* `last_hits` records how many pellets connected, `shots` and `flashes` count
  the trigger pulls — the playthrough reads all three.

## 25c — the muzzle flash (`_muzzle_flash`)

* Every shot now puts a small emissive sphere and an `OmniLight3D` (energy 2.4,
  5 m) at the muzzle for `FLASH_SECONDS 0.07`. It is one node with two children,
  freed on a timer, so it costs nothing to keep firing.
* Recoil is per weapon: `RECOIL_SHAKE 0.22` by default, `0.12` for the
  automatic rifle, `0.5` for the shotgun, and aiming with the sights still cuts
  it to 40 %.

## 25d — brake lights, weight transfer, tyre smoke (`scripts/vehicles/vehicle.gd`)

* `update_feedback(delta)` runs every physics frame. Every body that has a rear
  (car, jeep, truck, CNG, bike) registers its tail lamps in `_brake_lights`, and
  they swap between `TAIL_OFF_COLOR` and an emissive `TAIL_ON_COLOR` whenever
  the car is slowing, drifting or wrecked (`brake_lights_on()`).
* Weight transfer: the model leans about `TILT_MAX 0.055 rad` — nose up under
  power, nose down under the brakes — from the change in speed, smoothed over
  six steps. `model_tilt()` reports it.
* Tyre smoke: while `drifting` the car drops a puff every
  `SMOKE_INTERVAL 0.07 s` (`spawn_smoke_puff()`), a translucent sphere that
  grows to 2.4× and rises for 0.55 s before it frees itself.
  `smoke_puff_count()` counts them.

## Where the new guns come from

* `WeaponPickup` learned two shapes (a stubby shotgun with a wooden pump, an
  automatic rifle with a magazine) and a `despawn` flag, so a weapon *placed* in
  the world does not vanish after `DESPAWN_SECONDS 90`.
* `WorldBuilder._spawn_field_weapons()` (2024 only) leaves an automatic rifle
  with 60 rounds at `(-19, 0.2, 7)` and a shotgun with 16 shells at
  `(-14, 0.2, 16)` in the market. Same **E** contract as every other pickup.
* New locale keys: `weapon_auto_rifle`, `weapon_shotgun` (both locales — 464
  keys each).

## Tests

* Unit: `_test_new_guns` (pattern size, spread, falloff, auto flag, cadence,
  `weapon_stats`), `_test_car_feedback` (lamps off under power, on under the
  brakes, the body tilting, no smoke until the rear slides).
* Playthrough: `_check_guns` (pick both guns up with **E**, one shell = one
  shot = one flash, `last_hits >= 2` against a spawned hostile, holding the
  button fires at least three rounds), `_check_car_feedback` (lamps, dip, two
  smoke puffs, lamps out again).
* `tests/check_structure.py` gates the new functions, the pickup shapes, the
  field spawns and the locale keys.

## Verified (CI)

Green on `f85ba40` (`test` + `web`):

| what | result |
|---|---|
| scripts loaded | **98 files, 0 failures** |
| unit checks | **893 passed** (2 new Phase 25 suites) |
| playthrough | **0 failures**, all **32 missions** |
| pack check | **0 missing** |
| locale keys | **464** per locale (en + bn) |
| archive records | **26** |
| web smoke | PC + phone in Chromium, 0 console errors |

One fix on the way: the playthrough compared the automatic rifle's belt to a
hard-coded 60 while `equip()` *adds* to the shared pool — it now compares the
belt to itself.
