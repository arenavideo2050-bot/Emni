# Phase 22 — the GTA-flavoured pass

The ask was "make it feel like GTA 6". A primitive-shape game cannot become
Vice City, but the *feel* of that series is a short list of systems, and most
of them are reachable here: weather that changes the world, light that sells
it, cars that slide, guns that aim, police that search instead of teleport,
a phone in the pocket, a DJ on the radio and a sky with birds in it.

## 22a — weather (`scripts/systems/weather_system.gd`)

Four states, each a tuple of fog, a light multiplier and a rain amount:

| sky | fog | light | rain |
|---|---|---|---|
| `clear` | 0.0035 | ×1.00 | — |
| `overcast` | 0.010 | ×0.74 | — |
| `rain` | 0.014 | ×0.58 | 0.55 |
| `storm` | 0.019 | ×0.44 | 1.00 |

* Every chapter has a weighted table (`CHAPTER_TABLE`); 1971 can storm, 2024
  gets monsoon downpours. The sky turns over every 70–165 s, never repeating
  the state it is leaving.
* `TimeOfDay` gained `weather_scale` and `weather_flash` and *multiplies* them
  into the sun, so light still has exactly one owner. Lightning flashes the
  ambient for 0.18 s (`FLASH_STRENGTH 2.2`) and calls `AudioManager.play_thunder()`.
* Rain is one `CPUParticles3D` box (900 drops, 26 m across) that follows the
  player, so it costs nothing and works in every chapter.
* Cinematic look: the `Environment` now has bloom (`glow_enabled`,
  `glow_intensity 0.55`, `glow_hdr_threshold 1.0`) on top of the existing
  filmic tonemap, saturation and contrast.

## 22b — driving and shooting feel

* **Handbrake drift** (`vehicle.gd`): Shift in a vehicle (sprint on foot) locks
  the rear — `DRIFT_STEER_BOOST 2.1` turning, `DRIFT_SPEED_FLOOR 0.55` scrub,
  a tyre squeal (`play_skid()`), and `drifting` exposed for the HUD and tests.
* **Camera shake** (`third_person_camera.gd`): `add_shake()`, decayed on the
  spring arm. Car damage kicks it (`take_damage`), every shot kicks it
  (`RECOIL_SHAKE 0.22`), and the lens opens up with speed.
* **Aim down sights** (`player_combat.gd`): with a gun, right mouse raises the
  sights instead of guarding — the camera pulls in to `ADS_LENGTH 3.2` and the
  lens narrows to 50°, the aim cone tightens from `AIM_ASSIST_DOT 0.965` to
  `ADS_ASSIST_DOT 0.995`, and aimed hits do `ADS_DAMAGE_BONUS 1.35`.
* **Hit markers**: `HUD.show_hitmarker(aimed)` flashes a × (hot ✷ for aimed
  shots) at the reticle and fades in 0.45 s.

## 22c — police that search

`PursuitDirector` now runs a four-state machine: `clear` → `pursuing` →
`searching` → `clear`.

* For `DISPATCH_TIME 3 s` after a crime dispatch knows exactly where you are,
  so "pursuing" is honest even before a unit rounds the corner.
* Otherwise a unit within `SIGHT_RANGE 58 m` (× `NIGHT_SIGHT_FACTOR 0.68` at
  night) keeps the trail alive. No unit in range means no eyes.
* Lose them for `SIGHT_LOST_TIME 4 s` and they start sweeping your last known
  position for `SEARCH_TIME 20 s`; after that they give up a star and the state
  returns to `clear`. The HUD shows SPOTTED / SEARCHING.

## 22d — the phone (`scripts/ui/phone_ui.gd`, `scenes/ui/phone.tscn`)

Tab opens a phone over a world that keeps running. Four screens, ← → or the
buttons at the top, E/click to use:

* **Map** — your coordinates, the distance to the objective marker, and what
  the police are doing.
* **Radio** — the current station and the count on the dial; E tunes.
* **Photos** — how many shots are in `user://photos/` and where they live.
* **Info** — clock, weather, taka, kills.

The player is locked out of movement while it is up and the cursor is freed;
closing it hands control and the mouse back.

## 22e — radio DJ and living sky

* `RadioStation` now has a DJ: eight shared lines (`hud_dj_01…08`) with the
  station name dropped in, spoken on `DJ_PERIOD 24 s` while driving and on every
  tune, as a subtitle plus a dispatch click. `dj_line()` is what the phone and
  the tests read.
* `AmbientLife` (`scripts/systems/ambient_life.gd`) puts twelve birds in loose
  circles over the city: own radius (9–26 m), height (11–22 m), speed and
  flapping wings. They land when it rains and after dark (>0.92 night), and come
  back with the sun.

## Input

New actions: `handbrake` (Shift, vehicle only) and `phone` (Tab).

## Verification

* Unit: `_test_weather_states`, `_test_search_states`, `_test_drift_and_sights`,
  `_test_phone_tabs`, `_test_ambient_life`.
* Playthrough: `_check_weather` (storm thickens fog, drops the light, rains,
  then clears), `_check_phone` (open, change screens, tune, close),
  `_check_sights` (equip, aim, lens narrows, release), `_check_search`
  (pursuing → searching when the trail goes cold → clear), `_check_ambient_life`
  (birds leave in a storm, return after).
* `tests/check_structure.py` requires the new scripts and the phone scene.

## Verified

Green on `414ab24` (`test` and `web`): **93 scripts, 0 failures**, **744 unit
checks**, **PLAYTHROUGH: 0 failures** with all 31 missions, **PACK CHECK: 0
missing**, 436 localization keys per locale, 25 archive records.
