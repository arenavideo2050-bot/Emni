# Phase 7 — Streets, Fights and Missions That End in a Fight

**Goal (player request):** make the game play like a GTA-style
open-world action game — walk the streets, get into fights, and finish
missions by coming out on top — while staying inside the project's
rules: zero budget, Godot 4.x, data-driven chapters, verified history
kept separate from fiction.

## What was built

| System | File | Responsibility |
|---|---|---|
| CombatSystem (autoload) | `scripts/combat/combat_system.gd` | health, armour, taka, kills, damage resolution, death + respawn signals |
| PlayerCombat | `scripts/player/player_combat.gd` | left click / F three-hit combo (16 → 19 → 28), right click / Q guard (70% reduction), arm animation, small lunge |
| EnemyFighter | `scripts/combat/enemy_fighter.gd` | four presets (mastan, razakar, soldier, commander), chase + wind-up + strike AI, fists or rifle (raycast + tracer), stagger, health bar, death, taka drop |
| CombatDirector | `scripts/combat/combat_director.gd` | spawns the enemies of an encounter from mission data, reports survivors, respawns waves on `survive`, cleans up |
| HUD (extended) | `scripts/ui/hud.gd` | health bar, armour bar, taka, objective progress, enemies left, damage flash, knockout banner |
| GameRadar | `scripts/ui/radar.gd` | round minimap: player arrow, red enemies, grey people, gold objective |
| TouchControls (extended) | `scripts/ui/touch_controls.gd` | HIT button, BLOCK toggle, re-laid-out right-hand cluster |
| SaveSystem (extended) | `scripts/core/save_system.gd` | `money` and `kills` persist with the rest of the save |

## Mission data

Two new stage types, both validated in `MissionSystem.validate_mission_data()`:

```json
{ "type": "eliminate", "encounter_id": "1971_patrol", "enemy_type": "razakar",
  "count": 4, "marker_position": [-8, 0, -7],
  "spawn_points": [[-11, 0, -10], [-6, 0, -3], [-12, 0, -6], [-4, 0, -11]] }
```

```json
{ "type": "survive", "encounter_id": "1971_last_stand", "enemy_type": "razakar",
  "duration": 12.0, "count": 3, "spawn_points": [[-4, 0, -9], [4, 0, -9], [0, 0, -15]] }
```

Chapter content now uses them:

* 1952 · mission 03 — reach the university gate, then fight off three
  hired mastans attacking the procession (fists, no guns, no gore).
* 1971 · mission 03 — reach the radio mast, then clear a four-man
  Razakar patrol (rifles).
* 1971 · mission 05 — hold the camp gate for 12 seconds (endless
  waves) before the victory cutscene plays.

![Combat HUD, enemies and radar](combat_preview.jpg)

## Rules kept

* **No civilians are targets.** Only nodes in the `enemy` group can be
  hit; NPCs, historical figures and bystanders have no hurtbox.
* **No gore.** Hits flash, stagger and knock down; bodies fade after
  three seconds.
* **History unchanged.** Real events and real people are not part of
  any combat encounter; all fighters are fictional (the archive keeps
  marking fictional elements).
* **Zero assets.** All sounds (punch, whoosh, rifle) are synthesized
  in `AudioManager`; bodies are `CharacterRig` primitives.

## Tests

* `tests/run_tests.gd` — damage/armour maths, enemy presets, combat
  stage validation (missing count / duration / spawn points / unknown
  enemy type are rejected), required combat missions present.
* `tests/playthrough.gd` — the bot now fights: it walks up to each
  hostile, punches it down, and stands through `survive` stages.
* `tests/check_structure.py` — new files exist, every combat stage in
  every mission carries encounter/enemy/spawn data.

## Known gaps

* No vehicles, no weapons pickups for the player, no wanted level —
  the player fight is melee-only for now.
* No navigation mesh: enemies walk straight at the player and can get
  stuck on a wall corner.
* Enemy aim has no spread model; accuracy is a single raycast.
* Difficulty is flat (presets only); no per-chapter scaling yet.
