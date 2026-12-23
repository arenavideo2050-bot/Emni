# BANGLADESH: THE UNTOLD JOURNEY

A zero-budget, solo-developed historical third-person open-world game
covering Bangladesh's history from **1952 to 2024**.

**Engine:** Godot 4.x · **Language:** GDScript · **Targets:** Windows PC + Android

> Realistic first goal: a small, beautiful, fully playable **1952
> Dhaka** vertical slice. Chapters are added on the same architecture
> afterwards. See `documentation/ARCHITECTURE.md`.

## Status — Phase 6 (Testing & Release)

✅ All six phases · Bengali voice acting complete: all 27 dialogue
lines for all 7 NPCs · quality presets (Auto/Low/Medium/High) ·
release checklist in `documentation/RELEASE_CHECKLIST.md`.

Next: run the checklist on real hardware (Godot headless tests,
PC/Android smoke tests, exports) and add more chapters
(1990, 2013, 2018, 2024) on the same architecture.
See `documentation/PHASE_6_PLAN.md`.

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
godot --headless --path . res://tests/run_tests.tscn   # needs Godot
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
