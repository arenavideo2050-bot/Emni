# BANGLADESH: THE UNTOLD JOURNEY — Technical Architecture

Zero-budget strategy: **PC + Android, solo developer + AI agents.**
Engine: **Godot 4.x** (free, MIT, no royalties) · Language: **GDScript**.
3D modelling: Blender (free) · Textures: AmbientCG / Poly Haven (free).

> Honest scope note: a GTA-scale 1952–2024 open world is not realistic
> on a zero budget. The plan is a small, beautiful, **fully playable
> vertical slice** (1952, Dhaka) that proves the architecture, then
> chapters are added on the same systems. See `PHASE_1_PLAN.md`.

## 1. Core systems (autoloads)

| System | Responsibility |
|---|---|
| `SaveSystem` | Local JSON save (`user://savegame.json`): settings, progress, documents, position |
| `InputManager` | PC InputMap + Android touch state (joystick, camera drag, buttons) |
| `AudioManager` | Pooled SFX player, Master/Music/SFX bus volumes |
| `ChapterManager` | Data-driven chapter loading from `data/chapters/*.json` |
| `UIManager` | Pause state, mouse capture, pause-overlay registration |
| `CombatSystem` | Player health/armour/taka, kills, damage, death and respawn (Phase 7) |
| `DialogueSystem` | Data-driven dialogues with choices and effects |
| `MissionSystem` | Staged missions: `interact` / `talk` / `reach` / `cutscene` / `eliminate` / `survive` / `escape` |
| `CharacterSystem` | Playable characters, switching and persistence |
| `HistoricalArchive` | Collected documents + researched event records |
| `CutscenePlayer` | Data-driven cinematic camera playback |

Gameplay systems (non-autoload):

| System | Responsibility |
|---|---|
| `PlayerController` | Walk / sprint / jump, camera-relative movement, interaction scan, input lock |
| `ThirdPersonCamera` | SpringArm orbit camera (mouse + touch drag) |
| `WorldBuilder` | Procedural world; Phase 3+ replaced by modelled assets |
| `Interactable` / `NoticeBoard` / `MemorialSpot` | Base interactable + historical props |
| `NPC` | Named wandering NPCs with dialogues |
| `MissionMarker` | Floating gold objective marker |
| `PlayerCombat` | Three-hit melee combo, guard, punch animation (child of Player) |
| `EnemyFighter` | Armed hostile: chase / wind-up / strike / stagger / death |
| `CombatDirector` | Spawns encounter enemies from mission data, counts survivors, cleans up |
| `GameRadar` | Circular minimap (player facing, enemies, NPCs, objective) |
| `HUD` / `DialogueUI` / `ArchiveUI` / `TouchControls` / `PauseMenu` | In-game UI |
| `TimeOfDay` | Slow day/night clock driving the sun (Phase 16) |
| `JobBoard` / `FareStand` / `TeaStall` / `Safehouse` | Side work and services (Phases 12, 16) |
| `DeliveryJob` / `MetroStation` / `RickshawRide` | 2024 side work and fast travel (Phase 17) |
| `BlackoutDrill` / `PatrolSquad` | 1971 blackouts and the camp perimeter (Phase 17) |
| `ChopShop` | The yard that buys stolen cars (Phase 17) |
| `CarTheft` | The fence's three-step car order (Phase 18) |
| `CityPolice` | 2024 traffic sergeant, mobile court, loudspeaker (Phase 18) |
| `RowBoat` | The 1971 country boat as a water vehicle (Phase 19) |
| `TrafficSignal` / `BusStop` | 2024 crossing light and city bus (Phase 19) |
| `SignalFire` | The beacon on the 1971 far bank (Phase 20) |
| `FerryBoat` / `PatrolBoat` | The working ferry and the launch that chases it on the water (Phase 21) |
| `OwnedGarage` | Cars bought at the lot, stored in the save and rebuilt on the apron (Phase 21) |
| `RadioStation` | The dial in every car; overrides the heat score for 40 s (Phase 21) |
| `PhotoMode` | F2 hides the HUD, pulls the camera back, writes PNGs to `user://photos/` (Phase 21) |
| `WeatherSystem` | Four skies, fog, rain that follows the player, lightning; scales `TimeOfDay` (Phase 22) |
| `AmbientLife` | Twelve birds circling the city, grounded by rain and night (Phase 22) |
| `PhoneUI` | Tab phone: map, radio, gallery, info (Phase 22) |
| `CoverSystem` | C snaps to a wall, 30 % damage while tucked in (Phase 23) |
| `Showroom` | Bike, CNG and truck parked on pads in every chapter (Phase 23) |
| `InteriorBuilder` | Two baked rooms far off the map; `enter()` / `exit_room()` put the player in and back on the pavement (Phase 24) |
| `BuildingDoor` | Street and exit doors, interactable, remembers the door you came through (Phase 24) |
| `HeistSafe` | The clock-tower yard safe: three seconds of work, then the police (Phase 24) |
| `PlayerCombat` | Fists, pistol, rifle, automatic rifle (holds down) and shotgun (eight pellets with falloff); muzzle flash and per-weapon recoil (Phase 25) |
| `DriveableVehicle` | Brake lights, weight transfer and tyre smoke from `update_feedback()` (Phase 25); lane discipline, queues, overtaking and crossings (Phase 26) |
| `PedestrianCrossing` | Six painted stripes and the question the traffic asks: `is_occupied()` (Phase 26) |
| `PoliceCheckpost` / `SprayGarage` / `CarDealer` | Road-side systems (Phases 10, 11, 15) |

## 1b. Combat and mission completion (Phase 7)

Fighting is data-driven like everything else. A mission stage of type
`eliminate` lists `encounter_id`, `enemy_type`, `count` and
`spawn_points`; `survive` adds a `duration` and keeps sending waves.
`MissionSystem` stays node-free: `CombatSystem.enemy_defeated` is the
only link, `CombatDirector` owns the nodes.

```
player attack -> EnemyFighter.take_damage -> die()
            -> CombatSystem.register_enemy_defeated(encounter_id, reward)
            -> MissionSystem.notify_enemy_defeated() -> stage advances
```

Balance lives in `EnemyFighter.get_preset()` (mastan / razakar /
soldier / commander) and in `PlayerCombat` (16 / 19 / 28 combo damage,
0.3 blocking multiplier). The headless playthrough bot fights the same
encounters through `PlayerController.attack()`.

## 2. Chapter system

Chapters are **data, not code**. `ChapterManager.start_chapter(id)`
loads `data/chapters/<id>.json`, which declares year, title, location,
playable character, missions, historical events and spawn point.
Adding a chapter must never require changing core systems.

```json
{
  "chapter_id": "chapter_1952",
  "year": 1952,
  "title": "Language Movement",
  "location": "Dhaka",
  "playable_character": "student_01",
  "missions": ["mission_01", "mission_02", "mission_03"],
  "spawn": [0.0, 0.5, 8.0]
}
```

## 3. Save system

Local only — no backend, login or online service in v1. Saved:
settings (volumes, locale, quality), unlocked/completed chapters and
missions, collected documents, current chapter, player position,
play-time stats. Parsing deep-merges over defaults so future versions
never crash on old or partial save files.

## 4. Input

| PC | Android |
|---|---|
| WASD — move | Virtual joystick |
| Mouse — camera | Right-half drag — camera |
| E — interact | LOOK button |
| Shift — sprint | RUN toggle |
| Space — jump | JUMP button |
| Esc / P — pause | II button |

One `PlayerController` and one camera serve both platforms; only the
input mapping differs. Touch controls auto-show on touchscreen devices
or on the first touch event.

## 5. Graphics / performance targets

| Feature | PC | Android |
|---|---|---|
| Renderer | GL Compatibility | GL Compatibility |
| Resolution | 1080p | Dynamic / 720p target |
| Shadows | Medium | Low |
| NPC count | 15–25 | 5–10 |
| Target FPS | 60 | 30–45 |

Verify on a real low-end Android device before any release claim.

## 6. Historical research architecture

Every event gets a record in `data/historical_events/`:

```
Event ID · Date/Year · Location · Historical Context
Primary Sources · Secondary Sources · Witness Accounts
Conflicting Accounts · Verified Facts · Fictional Elements · Confidence Level
```

Verified history is never changed by player choices. Player decisions
affect only fictional characters' personal story and missions.
Fictional elements are always marked (`"fictional": true`).

## 7. Folder structure

```
project.godot · icon.svg · export_presets.cfg
assets/ (characters, environments, buildings, vehicles, props,
         animations, audio, textures)
scenes/ (main, player, npc, ui, missions, chapters/)
scripts/ (core, player, camera, systems, npc, missions, utilities)
data/ (chapters, characters, missions, dialogues, historical_events)
resources/ · localization/ (bn.csv, en.csv) · tests/ · documentation/
builds/ (pc, android)
```

Each file has one responsibility. AI agents must not change files
outside their assigned area without approval (see `AGENT_RULES.md`).
