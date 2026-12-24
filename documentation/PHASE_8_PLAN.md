# Phase 8 — streets on wheels, and guns on the street

Goal: the 1952/1971 maps should feel like a *place*, not a diorama. That
means traffic you can steal, and firearms you can pick up off the
ground after a fight — the two GTA-ish verbs that were still missing.

Everything still uses primitives, synthesized audio and the existing
interaction contract, so no new art pipeline, no new engine feature and
no extra download weight.

## 1. Drivable vehicles (cars, rickshaws, jeeps)

| Piece | File |
|---|---|
| The vehicle itself | `scripts/vehicles/vehicle.gd` (`DriveableVehicle`) |
| Street traffic | `scripts/vehicles/traffic_director.gd` (`TrafficDirector`) |
| Scene | `scenes/vehicles/vehicle.tscn` |

- `DriveableVehicle` is a `CharacterBody3D` on **collision layer 8**
  (mask 3 = world + player). The player's own mask gained layer 8, so
  you bump into cars instead of walking through them.
- Walk up and press **E** → `PlayerController.begin_driving()` locks
  walking, hides the pedestrian body and hands the camera to the car
  (`ThirdPersonCamera.drive_target`, which eases the yaw behind the
  vehicle so steering matches what you see).
- While driving: **W/S** (or the touch stick) is throttle/reverse,
  **A/D** steers, **Space** is the horn, **E** gets out. Steering grip
  scales with speed, so a slowly rolling rickshaw turns tighter than a
  car at full tilt.
- Getting out drops the player 2.4 m to the left of the door, not into
  the road ahead.
- Each body is built from boxes/cylinders: paint, glass, bumpers,
  headlights and four spinning wheels (the jeep's spare wheel is
  deliberately excluded from the spin list).
- `kmh()` drives the km/h readout in the HUD.

### Traffic

`TrafficDirector.setup(chapter_id)` is called by `Game` once the chapter
is live (not in `_ready`, so the spawns always match the streets you are
standing on):

| Chapter | Moving | Parked (yours to take) |
|---|---|---|
| 1952 Dhaka | two cars on the north–south road, a rickshaw on the east–west road | car at `(-6.5, 0.2, 12)` |
| 1971 camp | two jeeps on the dirt track | jeep at `(-7.0, 0.2, 13)` |

Autopilot vehicles loop their waypoints at ~55 % of top speed and
**brake when the player is within 3.4 m**, so traffic never shoves you
through a wall mid-mission (and it reads as a Dhaka driver giving way).

## 2. Firearms

| Piece | File |
|---|---|
| Weapon stats + shooting | `scripts/player/player_combat.gd` |
| Drops | `scripts/combat/enemy_fighter.gd` (`_drop_weapon`) |
| Pickup | `scripts/combat/weapon_pickup.gd`, `scenes/combat/weapon_pickup.tscn` |

| Weapon | Damage | Cooldown | Range | Where |
|---|---|---|---|---|
| Fists | 16 | 0.42 s | 2.35 m | default |
| Pistol | 18 | 0.38 s | 30 m | pickups / test drop |
| Rifle | 26 | 0.55 s | 42 m | drops from razakars, soldiers, commanders |

- Enemies whose preset weapon is a rifle drop it **70 %** of the time;
  the pickup spins above a soft ground glow and despawns after 90 s.
- **E** picks it up: the player keeps one weapon and a shared ammo pool
  (a pistol pickup brings 22 rounds, a rifle brings 14). Ammo shows
  under the taka counter; running dry switches back to fists.
- Shooting uses an aim-assist cone (~15° either side of the player's
  facing) plus a line-of-sight ray, so you hit the hostile you are
  actually looking at without needing a pixel-perfect reticle. A bright
  tracer shows the shot for 60 ms.
- Melee is untouched: same combo `[16, 19, 28]`, same block (0.3×), same
  death/respawn flow. You cannot shoot from the driver's seat.

## 3. HUD, touch and localization

- New readouts: **weapon · ammo** (top-left, under taka) and **km/h**
  (bottom-left on PC, above the objective line on phones so the virtual
  joystick keeps its corner).
- The touch action button now says *Drive* / *Pick up* / *Talk* / *Look*
  depending on what is in range; while driving, the same button gets you
  out.
- Every new string exists in both `localization/bn.csv` and
  `localization/en.csv` (identical key sets, 153 keys): `hud_prompt_vehicle`,
  `hud_prompt_exit`, `hud_prompt_weapon`, `hud_touch_drive`,
  `hud_touch_pickup`, `weapon_fists`, `weapon_pistol`, `weapon_rifle`,
  `hud_vehicle_speed`, `hud_drive_hint`, `hud_weapon_hint`.

## 4. Historical integrity (unchanged rules)

- Traffic and weapons are period dressing: no real person is a target,
  civilians are never targets, there is no gore and no blood decal.
- Firearms belong to the same fictional armed combatants Phase 7 already
  introduced; real history, dates, documents and dialogue are untouched.
- A car horn and engine crank are synthesized in `audio_manager.gd`
  (like every other Phase 7/8 sound), so no new asset licence is needed.

## 5. What it looks like

![Driving the 1952 car, HUD speed and radar](vehicle_preview.jpg)

Rendered by CI (`tests/screenshots.tscn`, software OpenGL, UI in Bangla).
The parked car was driven onto the brick road for the shot.

## 6. Tests (CI, Godot 4.3 headless)

- `tests/run_tests.gd`: `_test_weapon_stats()` (fists stay melee, rifle
  outranges/hits harder than the pistol, unknown weapon falls back) and
  `_test_vehicle_assets()` (vehicle + pickup scenes load, layer 8,
  interaction contract, `game.tscn` runs `TrafficDirector`).
- `tests/playthrough.gd`: `_check_driving()` (traffic spawns, E enters,
  the car really moves, speedometer reads, E exits) and
  `_check_weapon_pickup()` (prompt, pickup arms the player, firing spends
  a round, back to fists) — then all 10 missions still finish.
- `tests/check_structure.py` gained the new scripts/scenes.
- `tests/screenshots.gd` renders a third CI image, `builds/drive.jpg`,
  so the car, HUD speed and camera can be eyeballed in every run.
