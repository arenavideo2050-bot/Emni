# BANGLADESH: THE UNTOLD JOURNEY

A zero-budget, solo-developed historical third-person open-world game
covering Bangladesh's history from **1952 to 2024**.

**Engine:** Godot 4.x · **Language:** GDScript · **Targets:** Windows PC + Android

> Realistic first goal: a small, beautiful, fully playable **1952
> Dhaka** vertical slice. Chapters are added on the same architecture
> afterwards. See `documentation/ARCHITECTURE.md`.

## Status — Phase 2 (Core Gameplay Systems)

✅ Phase 1 foundation · NPC dialogues with choices · staged mission
system (5-mission Chapter 1952 chain) · objective markers + HUD
tracker · character switching (Tab/C) · Historical Archive (H) ·
mission-aware save/resume · localization (English / বাংলা).

Next: **Phase 3 — Chapter 1952 world** (Blender models, cutscenes).
See `documentation/PHASE_2_PLAN.md`.

## Quick start

1. Install Godot 4.3+ (<https://godotengine.org/>).
2. Open this folder as a project and press **Run**.
3. **New Game** → WASD to walk, mouse to look, **E** to interact,
   **Shift** to sprint, **Space** to jump, **Esc** to pause.

## Controls

| PC | Android |
|---|---|
| WASD — move | Virtual joystick |
| Mouse — camera | Drag right half — camera |
| E — interact | LOOK button |
| Shift — sprint | RUN toggle |
| Space — jump | JUMP button |
| Esc / P — pause | II button |

## Tests

```bash
python3 tests/check_structure.py          # no Godot needed
godot --headless --path . -s tests/run_tests.gd   # needs Godot
```

## Structure

```
project.godot            # engine config, input actions, autoloads
scenes/                  # main menu, game, player, NPC, UI
scripts/                 # core autoloads, player, camera, systems, UI
data/                    # chapters, missions, characters, events (JSON)
localization/             # bn.csv, en.csv
assets/                  # free, licence-verified assets only
tests/ · documentation/ · builds/
```

## Publishing plan

PC via GitHub Releases / itch.io (free). Android via direct APK first,
Google Play Store later ($25 one-time registration fee).
