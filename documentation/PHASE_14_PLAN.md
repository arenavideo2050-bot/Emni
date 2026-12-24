# Phase 14 Plan — chapter 1970, the election

1970 is the hinge of the whole story: an election that was won, counted and
never honoured. It sits between the 1969 uprising and 1971.

## What is new

- `data/chapters/chapter_1970.json` — year 1970, "Election 1970 / নির্বাচন ১৯৭০",
  Dhaka, Abdul again, five missions, an intro cutscene and
  `next_chapter: chapter_1971` (so the chain is now 1952 → 1969 → 1970 → 1971).
- The Dhaka city build was factored out into `_build_dhaka_city()` and is shared
  by 1952, 1969 and 1970. 1970 dresses it with **election posters
  ("VOTE / ভোট")** and a **polling station**: table, sealed ballot box, booth
  panels and a queue of voters, plus a polling agent to talk to.
- Winter-haze lighting for the chapter.

## The five missions

| # | Mission | Stages |
|---|---|---|
| 1 | The Ballot Notice | read the election notice (`interact`) |
| 2 | The Polling Agent | talk to Matiur (`talk`, new dialogue) |
| 3 | Protect the Station | reach the station, drive off the men after the ballot boxes (`eliminate`) |
| 4 | Count the Votes | hold the station through the count, then lose the patrol (`survive` + `escape`) |
| 5 | The Result | gather at the memorial (`cutscene`) |

## History, kept honest

Two archive records ship with the chapter, both `draft_needs_verification`:

- **12 November 1970 — the Bhola cyclone.** The deadliest tropical cyclone on
  record for the region; death-toll estimates vary between roughly 300,000 and
  500,000, so the game refuses to print a single figure as fact. The slow relief
  response is recorded as a political fact of the period.
- **7 December 1970 — the election.** One man, one vote; the Awami League won
  160 of East Pakistan's 162 general seats and 167 of the 300-seat National
  Assembly with the reserved seats. The result was never implemented, which
  leads straight into 1971.

No party symbols, posters or real politicians are shown in game: the posters
only say VOTE, and every named character is fictional. Civilians are never
targets; there is no gore.
