# BANGLADESH: THE UNTOLD JOURNEY

A zero-budget, solo-developed historical third-person open-world game
covering Bangladesh's history from **1952 to 2024**.

**Engine:** Godot 4.x · **Language:** GDScript · **Targets:** Windows PC + Android

> Realistic first goal: a small, beautiful, fully playable **1952
> Dhaka** vertical slice. Chapters are added on the same architecture
> afterwards. See `documentation/ARCHITECTURE.md`.

## Status — first verified build (Alpha)

Chapters 1952 and 1971 are playable with placeholder (primitive-shape)
graphics and original synthesized music. CI (`.github/workflows/tests.yml`, Godot 4.3) checks that
every script loads, runs the unit tests, has a bot finish all 10
missions, and checks the exported pack, and plays the Web build in Chromium (PC and phone).

**Not yet verified:** real Windows and Android devices, touch controls
by hand, performance, and an independent check of the historical text.
**Not yet made:** Blender models, chapters after 1971.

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
godot --headless --path . --import        # once, after cloning
godot --headless --path . res://tests/run_tests.tscn
godot --headless --path . res://tests/playthrough.tscn   # resets the local save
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

---

## 🎮 অন্য প্রজেক্ট: ষোল গুটি (`docs/`)

এই রিপোতে আরেকটা খেলা আছে — বাংলার ক্লাসিক **ষোল গুটি** (১৬ গুটির বোর্ড খেলা) একটা ছোট PWA, `docs/` ফোল্ডারে: কম্পিউটার প্রতিপক্ষ (সহজ/মাঝারি/কঠিন AI), দাবার ঘড়ি, অফলাইন ইনস্টল, দুইজন মোড। সম্পূর্ণ নিয়ম ও ডকুমেন্টেশন: [docs/README.md](docs/README.md)। চালান: `npm start` → `http://localhost:4173`।
