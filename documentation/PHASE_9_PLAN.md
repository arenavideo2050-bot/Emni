# Phase 9 — heat, chases and wrecks

Phase 8 put traffic and guns on the street. Phase 9 is the loop around
them: fire a weapon and the patrol comes looking, chase you, shoot your
car, and you either lose them or end up with a burning wreck.

No new art, no new audio files — the same primitives and the same
synthesized sounds, plus one small state machine.

## Wanted level (0–3 stars)

`scripts/combat/pursuit_director.gd` (`PursuitDirector`, a node in
`game.tscn`) owns the heat.

- Every shot fired **from behind the wheel** raises heat by one
  (`PlayerCombat.shot_fired` → `Game` → `raise_heat()`); the level caps at
  **3 stars**. Fighting on foot against the mission's own fighters does
  not escalate, so a firefight never turns into an accidental chase.
- **While driving**, a patrol car spawns 17 m behind and hunts the
  player's car (`scripts/vehicles/pursuit_vehicle.gd`). Heat 3 means up to
  three of them.
- **On foot with 2–3 stars**, armed pursuers spawn behind the player
  (mastans in 1952, razakars in 1971 — the same fictional combatants as
  Phase 7, never civilians).
- Heat decays after **26 s** without a fresh shot, and escaping beyond
  **42 m** for **6 s** drops one star (the stars in the HUD turn off).
- Being knocked out calls `pursuit.clear()`: no chasers during the
  respawn, so a mission stage cannot be soft-locked by a chase.

The HUD shows one **★** per level under the radar (`hud.set_wanted`), and
the toasts explain the rule (`hud_chase_hint`, `hud_wanted_cleared`).

## Drive-by shooting

- While sitting in a car, the attack button (**Left click / F**, or the
  phone's HIT button) fires the weapon you are carrying.
- `PlayerCombat.aim_source` is set to the car by
  `PlayerController.begin_driving()`, so shots leave along the car's nose
  and the aim-assist cone follows it. Melee stays disabled in the seat.
- `can_act()` now treats "locked because driving" as "still allowed to
  shoot", which is what makes the drive-by possible without a second
  input path.

## Vehicle damage and wrecks

- Every vehicle has `max_health = 120`; gunfire from patrols, or your own
  shots at other cars, calls `take_damage()`.
- Below **45 %** health the car starts smoking; at **0** it becomes a
  wreck: the driver is thrown out, the paint goes black, the smoke
  doubles, it leaves the `interactable` group (nobody can drive it) and
  the HUD toasts `hud_vehicle_wrecked`.
- Chasers shoot the **car** while you are driving and the **person** when
  you are on foot, so getting out under fire is a real decision.

## Files

| Piece | Path |
|---|---|
| Wanted level + spawner | `scripts/combat/pursuit_director.gd` |
| Armed chaser vehicle | `scripts/vehicles/pursuit_vehicle.gd`, `scenes/vehicles/pursuit_vehicle.tscn` |
| Wreck + chase steering | `scripts/vehicles/vehicle.gd` |
| Drive-by aim | `scripts/player/player_combat.gd`, `scripts/player/player_controller.gd` |
| Stars + toasts | `scripts/ui/hud.gd`, `scripts/main/game.gd` |

## Tests

- `tests/run_tests.gd` → `_test_pursuit()`: wanted caps at 3, `clear()`
  resets it, the patrol scene loads with health and `take_damage`, a car
  at zero health becomes a wreck with an empty prompt, `shot_fired`
  exists.
- `tests/playthrough.gd` → `_check_drive_by()`: fire from the driver's
  seat, ammo drops, the wanted level rises, then clears — and all ten
  missions still finish. The chase is cleared before the missions so the
  bot's route cannot be disturbed (the same reason traffic brakes for
  pedestrians).
- CI renders a `chase` screenshot next to `menu`, `game`, `drive` and
  `combat`.

## What it looks like

![Two wanted stars, the player's car and the patrol jeep ahead](chase_preview.jpg)

CI render (`tests/screenshots.tscn`) of the drive-by wanted level: two
stars under the radar, the 1952 car on the university road, and the
patrol jeep that spawned ahead of it.

## Historical integrity

Unchanged rules: pursuers are the fictional armed groups the missions
already use, civilians are never targets, there is no gore — a wreck is a
blackened car with smoke, not an injury scene — and no real historical
event, date or document is involved.
