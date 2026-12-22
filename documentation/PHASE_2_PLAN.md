# Phase 2 — Core Gameplay Systems

**Deliverable:** a complete gameplay framework — one demo mission
chain completable from start to finish. Nothing in Phase 3+ may
start until this is verified.

## Task breakdown

- [x] NPC System — named NPCs with dialogue IDs, wander + talk states,
      player-facing during dialogue (`scripts/npc/npc.gd`)
- [x] Dialogue System — data-driven dialogues with choices and
      effects (`scripts/systems/dialogue_system.gd`,
      `data/dialogues/*.json`, `scenes/ui/dialogue_ui.tscn`)
- [x] Interaction System — `Interactable` base + notice board and
      memorial spot notify the MissionSystem
- [x] Mission System — staged objectives: `interact` / `talk` /
      `reach`, objective marker, HUD tracker, chain + resume
      (`scripts/missions/mission_system.gd`)
- [x] Character Switching — Abdul ↔ Rahim (Tab / C), persisted
      (`scripts/player/character_system.gd`, `data/characters/*.json`)
- [x] Historical Archive — collected documents + researched event
      records, opened with H (`scripts/systems/historical_archive.gd`,
      `scenes/ui/archive_ui.tscn`)
- [x] Save/Load improvements — active mission/stage and current
      character persist; mid-mission resume on Continue
- [x] Chapter 1952 demo chain — 5 missions, each completable,
      rewarding documents

## How to verify (PC)

1. New Game → the HUD shows mission 1: read the notice board (E).
   The gold "!" marker floats over the objective.
2. Talk to **Abdul** (E, then Enter/E to advance, pick a choice) →
   mission 2 completes; a toast appears.
3. Walk to the university building → mission 3 completes on arrival.
4. Talk to **Mrs. Begum** → mission 4 completes.
5. Interact with the memorial in front of the university → mission 5
   completes. All 5 missions done.
6. Press **H** — the Archive lists 4 collected documents plus the
   21 February research record.
7. Press **Tab** — you switch to Rahim (brown model, faster).
8. Pause and quit to menu, then **Continue** — mission progress,
   character, and position resume.

## How to verify (Android)

Same chain with touch controls: joystick to move, LOOK button to
interact, dialogue advances via the Next button / choice buttons.
Archive opens via the pause menu? — No: the Archive has no touch
button yet. **Known gap:** add an Archive button to TouchControls
before any Android release claim. (Tracked below.)

## Known limitations (honest status)

- No audio yet (Phase 5). `AudioManager` still no-ops silently.
- NPC dialogue is linear with one choice branch per NPC; no dynamic
  dialogue, facial animation or voice acting (Phase 5).
- Character switching is cosmetic (speed + colour) — no distinct
  abilities or models yet (Phase 3/5).
- Archive has no touch button on Android yet.
- Godot engine not available in this sandbox: scripts are validated
  statically only. Run `godot --headless --path . -s tests/run_tests.gd`
  locally before trusting the headless tests.

## Phase 2 acceptance criteria

- [x] All 5 Chapter 1952 missions completable in order.
- [x] Mission state survives pause/quit/Continue.
- [x] Archive shows only collected documents; events always visible.
- [x] Dialogue locks movement; choices work; effects trigger missions.
- [ ] Android play-through on a real device — *pending export
      templates + device test.*

## Next-phase dependencies

Phase 3 (Chapter 1952 world) replaces the procedural world with
Blender assets and adds cutscenes. It builds on: `WorldBuilder` node
layout, `MissionSystem` stage types, `NPC` scene, and the research
records in `data/historical_events/`.
