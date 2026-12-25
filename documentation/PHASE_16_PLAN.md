# Phase 16 Plan — side work, a clock, and the city today

Three additions that make the world feel lived-in: something to do between
missions, a sun that moves, and a fifth chapter set in modern Dhaka.

## 16a. Camp work board and a tension theme

- `scripts/systems/job_board.gd` (camp only, `(2.6, 0, 8.4)`): press **E**,
  take a chore, walk to the green beam within 70 s and be paid **৳60**
  (8 s cooldown). It is the on-foot cousin of the fare stand — no mission
  chain, no menu.
- The board is only registered as an interactable inside 1971, so it cannot
  leak a prompt into the other chapters.
- `chase_theme.wav`: a fast, low tension track. `Game._update_music_for_heat()`
  switches to it at **two stars** and switches the chapter's own theme back
  when the heat dies down.

## 16b. A day/night clock

`scripts/systems/time_of_day.gd` — a slow clock (90 real seconds per in-game
hour) that drives the sun:

| Chapter | Opens at |
|---|---|
| 1952 | 09:00 |
| 1969 | 16:00 |
| 1970 | 11:00 |
| 1971 | 17:36 — dusk, so the searchlight helicopter matters |
| 2024 | 10:00 |

`TimeOfDay.sun_state(hour)` is pure: elevation, day factor, colour (white at
noon, warm at dusk, blue at night), energy and an ambient multiplier. The
chapter's own lighting still sets fog and the ambient baseline; the clock only
moves the sun around it. Nothing in the rules depends on the clock — it is
mood, and the world gets dark if you play long enough.

## 16c. Chapter 2024 — Dhaka Today

- `data/chapters/chapter_2024.json` — year 2024, "Dhaka Today / আজকের ঢাকা",
  its own playable character (**Ayaan**, a student, fictional), intro cutscene
  and `city_2024.wav`.
- `_build_2024_world()` reuses the Dhaka city and adds eight towers, a
  billboard and a **metro viaduct** over the cross road.
- Five missions: the city archive, the rickshaw puller Karim, the jam, a
  scuffle under the metro, and the memorial.
- One archive record, "Dhaka in the 2020s": density, rickshaws and the MRT-6
  metro (December 2022) — and an explicit note that the chapter is fiction and
  **does not dramatise recent politics**; no living political figure appears.

The story chain is now **1952 → 1969 → 1970 → 1971 → 2024**, five chapters,
**27 missions**, and the bot plays all of them.
