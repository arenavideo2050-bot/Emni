# Release Checklist — Bangladesh: The Untold Journey

Run through this before any public build. Nothing here is done
until it is checked on real hardware.

## 1. Automated checks

- [ ] `python3 tests/check_structure.py` passes
- [ ] `godot --headless --path . res://tests/run_tests.tscn` passes
- [ ] Project opens in Godot 4.3+ with zero script errors in the log

## 2. PC smoke test (Windows build)

- [ ] New Game → complete both chapters (1952 + 1971)
- [ ] Continue resumes mid-mission after quit
- [ ] Settings: volume, language (en/bn), quality (Auto/Low/Med/High)
- [ ] Pause, quit to menu, chapter switching keeps progress
- [ ] Bengali voice lines play in bn locale; English has subtitles

## 3. Android smoke test (real device, low-end if possible)

- [ ] APK installs and launches
- [ ] Joystick moves, camera drag orbits, LOOK/JUMP/RUN/pause work
- [ ] Archive opens via the Archive button
- [ ] 30+ FPS target in the camp world; 60 target on PC
- [ ] Save survives app kill and restart
- [ ] Voice lines play (check SFX volume routing)

## 4. Export setup

- [ ] Export templates installed, matching the editor version
- [ ] Windows preset exports to `builds/pc/`
- [ ] Android preset exports to `builds/android/` (arm64-v8a)
- [ ] `export_presets.cfg` reviewed; version bumped for the release

## 5. Content checks

- [ ] All dialogue in both languages (no raw keys on screen)
- [ ] All historical claims match `data/historical_events/` records
- [ ] Fictional elements marked; no disputed figures shown as fact
- [ ] All assets have verified free licences (see AGENT_RULES.md)

## 6. Distribution

- [ ] PC: GitHub Releases / itch.io upload
- [ ] Android: direct APK sharing first; Google Play Store later
      ($25 one-time registration fee)

Known blockers for a first public release: no Godot/Android test
device in the development sandbox, music track not yet recorded,
Kaloo/Fatema/Begum-line-4 voice pass pending.
