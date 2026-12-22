# Phase 6 — Testing & Release

**Deliverable:** release candidates for PC and Android. This phase
is mostly verification — the game itself is complete for the
1952 + 1971 scope.

## Done in this pass

- [x] Voice pass 2 — Ayesha (complete), Rahim (complete),
      Begum (3 of 4 lines). Abdul and Rafiq were done in Phase 5.
- [x] Quality settings — Auto/Low/Medium/High in Settings;
      shadows, dust density and fog scale per preset
      (Auto = Medium on touch, High on PC)
- [x] Release checklist (`documentation/RELEASE_CHECKLIST.md`)
- [x] Test suite extended: 20 voice files, both chapters,
      cutscenes, characters, documents

## Done in the final voice pass

- [x] Voice pass 3 — Begum line_4, Kaloo (3 lines), Fatema (3 lines).
      All 27 dialogue lines for all 7 NPCs are now recorded.

## Remaining (need the developer's hardware)

- [ ] Godot headless test run + zero-error project open
- [ ] PC smoke test on Windows
- [ ] Android smoke test on a real device (joystick, archive
      button, FPS, save survival)
- [ ] Export templates installed; Windows + APK/AAB builds
- [ ] Music track (Audacity / licensed free track)

## Release strategy (unchanged)

| Release | Contents |
|---|---|
| Alpha 0.1 | Player + basic world |
| Alpha 0.2 | NPC + mission + dialogue |
| Demo 0.5 | Complete Chapter 1952 |
| Beta 0.8 | Multiple historical chapters |
| Version 1.0 | Full planned story and chapters |

PC via GitHub Releases / itch.io (free). Android via direct APK
first, Google Play Store later ($25 one-time fee).
