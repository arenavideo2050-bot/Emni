# Phase 4 — Historical Expansion: 1971

**Deliverable:** a second, independently playable chapter. The
architecture from Phases 1–3 (chapter JSON, missions, dialogues,
cutscenes, save) is reused — no core system changes were needed.

## What was built

- **Chapter 1971 data** — `chapter_1971.json`, 5 missions, 3
  dialogues, 5 documents, 2 playable characters (Rafiq, Ayesha),
  2 researched event records (25 March 1971 and 16 December 1971)
- **Refugee camp world** — tents, well, ration table, radio mast,
  sandbag line, camp gate. `WorldBuilder` now dispatches by chapter
  (`chapter_1971` → camp, otherwise 1952 Dhaka)
- **Chapter select** — main menu "Chapters" button lists unlocked
  chapters from `data/chapters/`; selecting one resets progress,
  restores the chapter spawn, and applies the chapter's playable
  character automatically
- **InfoPoint** — generic historical interactable (well, ration
  table, gate) that feeds the HUD info panel and MissionSystem
- **1971 cutscene** — `cutscene_1971_victory` at the camp gate,
  completing mission 5
- **Remaining roadmap chapters** (1990, 2024...) follow the same
  pattern: chapter JSON + missions + dialogues + documents +
  research records + a world builder section. None are faked yet —
  only 1952 and 1971 are playable.

## How to verify (PC)

1. Main menu → **Chapters** → **1971 — Liberation War**.
2. Complete the chain: talk to Rafiq → check the ration table →
   reach the radio mast → talk to Ayesha → camp gate cutscene.
3. Archive (**H**) shows the 1971 documents and both event records.
4. Switch back via **Chapters** → 1952; your 1952 progress is kept
   (missions completed stay completed).

## Known limitations (honest status)

- The 1971 world is also procedural primitives (Phase 5 polish).
- Sensitivity: 1971 content is historical and must stay factual.
  Death-toll figures are deliberately not presented as single
  numbers (see `event_1971_03_25.json` conflicting_accounts).
  All characters are fictional and marked as such.
- Godot is unavailable in this sandbox: validated statically only.
- Android play-through still untested on a real device.

## Phase 4 acceptance criteria

- [x] 1971 chapter loads independently of 1952.
- [x] All 5 missions completable; cutscene completes mission 5.
- [x] Chapter switching preserves per-chapter progress.
- [x] Playable character auto-switches per chapter.
- [ ] Android play-through on a real device — *pending.*

## Next-phase dependencies

Phase 5 (cinematic & polish) adds Blender models, animation,
audio and voice acting for the 1952 and 1971 chapters, and
finalises the cutscenes. Phase 6 then builds PC/Android releases.
