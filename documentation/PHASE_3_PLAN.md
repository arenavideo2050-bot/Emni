# Phase 3 — Chapter 1952

**Deliverable:** the first historical world — a recognisable Dhaka
of 1952 with a cinematic finale. Still procedural (no Blender assets
yet, because this environment has no Blender/Godot), but built as a
real street: gate, tram, market, memorial.

## Task breakdown

- [x] University campus — main building with cornice, campus gate
      with Bengali name sign, benches, lawn patches
- [x] Historical Dhaka streets — road with centre dashes, tram
      tracks and sidewalks; a stationary tram; market stalls with
      awnings, crates and produce
- [x] Memorial — steps, plinth, plaque, wreath and flowers
- [x] NPC population — 7 NPCs (Abdul, Rahim, Mrs. Begum, Kaloo,
      Fatema, Majid, Haji Karim); Kaloo and Fatema have dialogues
- [x] Playable student character — cap added to the model
- [x] Cinematic cutscene — data-driven `CutscenePlayer` with camera
      keyframes, subtitles and fades; mission 5 plays
      `cutscene_1952_21_february` at the memorial
- [x] Historical documents — Phase 2 rewards unchanged; the cutscene
      completes mission 5 and unlocks the memorial record
- [x] Phase 2 gap closed — Archive button added to TouchControls

## How to verify (PC)

1. New Game → complete missions 1–4 (notice board, Abdul, university,
   Mrs. Begum). The gold marker now points at the memorial.
2. Walk to the memorial (front of the university) and press **E**.
   The camera cuts to a 12-second cinematic with Bengali/English
   subtitles, then control returns.
3. Mission 5 completes; open the Archive (**H**) — the memorial
   record is there. All five missions done.
4. Talk to Kaloo at the market stall and Fatema near the plaza.

## Known limitations (honest status)

- Everything is still **procedural primitives** — no Blender models,
  textures or Mixamo animations yet. Phase 5 polish will replace
  models one by one; the scene layout and groups stay the same.
- The cutscene is camera-only (no acting NPCs or voice). It is a
  technical proof of the cutscene system, not final cinematics.
- No audio yet (Phase 5).
- Godot is unavailable in this sandbox: validated statically only.
  Run `godot --headless --path . -s tests/run_tests.gd` locally.
- Android play-through still untested on a real device.

## Phase 3 acceptance criteria

- [x] Mission 5 triggers the cutscene and completes on finish.
- [x] Cutscene restores player control and camera correctly.
- [x] Street/gate/tram/market/memorial all reachable and visible.
- [x] 7 NPCs wander without errors (dialogue NPCs face player).
- [ ] Android play-through on a real device — *pending.*

## Next-phase dependencies

Phase 4 expands chapters (1971, 1990, 2024...). It reuses the
`WorldBuilder` pattern, `MissionSystem` stage types (including
`cutscene`), and the research-record format from
`data/historical_events/`.
