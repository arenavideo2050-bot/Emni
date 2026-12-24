# Phase 13 Plan — chapter 1969, the mass uprising

The game promised Bangladesh's story from 1952 to 2024. This phase adds the
missing hinge between the Language Movement and the Liberation War: the
**1969 mass uprising (গণঅভ্যুত্থান)**.

## What is new

- `data/chapters/chapter_1969.json` — year 1969, "Mass Uprising / গণঅভ্যুত্থান",
  Dhaka, the same playable student (Abdul, seventeen years older), five
  missions, an intro cutscene and `next_chapter: chapter_1971`.
- The 1969 city reuses the 1952 streets (it is the same Dhaka) and dresses them
  with the movement's **"11 POINTS / ১১ দফা" placards** and a new crowd —
  a student organiser, a mill worker, a teacher and two students.
- Late-afternoon amber lighting for the chapter (`Game._apply_chapter_lighting`).

## The five missions

| # | Mission | Stages |
|---|---|---|
| 1 | The Eleven Points | read the students' notice (`interact`) |
| 2 | The Organiser | talk to Nasir (`talk`, new dialogue) |
| 3 | Curfew Crackdown | reach the university gate, then fight off the armed squad (`eliminate`) |
| 4 | Hold the Line | survive the curfew crackdown, then lose the patrol (`survive` + `escape`) |
| 5 | The Eleventh Hour | the final march (`cutscene`) |

## History, kept honest

Three real events ship with the chapter, each as a `draft_needs_verification`
archive record with verified facts, sources to collect and a note about what is
fictional:

- **4 January 1969** — the All-Party Students' Action Committee and the
  eleven-point demand.
- **15 February 1969** — Sergeant Zahurul Haq dies in custody; the uprising
  reaches its height.
- **25 March 1969** — Ayub Khan hands power to Yahya Khan under martial law.

The armed squads you fight are fictional combatants; civilians are never
targets and there is no gore. The killing of Zahurul Haq is described in the
archive, not dramatised.

## Plumbing

- Chapters now declare `intro_cutscene` (1952 and 1969 both have one; the
  hard-coded 1952 check is gone) and `next_chapter`, which
  `Game._unlock_next_chapter()` unlocks when the chapter's last mission ends.
- `SaveSystem` starts with all three chapters unlocked so the chapter select
  works on a fresh save.
- Pursuit foot pursuers use the era's type: mastan (1952), soldier (1969),
  razakar (1971).
- CI plays all three chapters: 15 missions instead of 10, with a 1969 world
  check for the placards and the crowd.
